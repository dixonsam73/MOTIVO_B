-- B-51. Blocking follows the Connected account. PRODUCTION APPLY.
-- APPLIED 2026-12-13, with Samuel's approval, after the read-only preflight
-- (…-preflight-production.sql) matched. Final row: applied | 0 | 2 | 3.
-- Verified the same day by supabase/tests/b51/verify-production.sh (41 pass,
-- real member sessions). Do not run again: the guard refuses a second run.
-- Prepared and rehearsed locally first (supabase/tests/b51/rehearse.sh).
-- Run: supabase db query --linked -f supabase/sql/2026-12-13-b51-account-blocks-apply-production.sql
-- The body between the timeouts and the readback is the migration
-- supabase/migrations/20261213120000_b51_account_blocks.sql verbatim (the
-- rehearsal checks this). The guard runs inside the transaction: an existing
-- table, or any of the three functions not being exactly production's
-- current body, raises and nothing is changed.
-- Expect the final row: applied | 0 | <follows> | <comments>
-- "NOT APPLIED" or an error means it did not apply.
-- The exit code is 0 even on failure: read the response.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='60s';
-- B-51. Blocking follows the Connected account (prepared 2026-12-13).
--
-- Until now a block lived on one device. The app removed both follow rows and
-- hid the person there; nothing on the server remembered the block, so it did
-- not hold on the member's other devices, and the blocked person could ask to
-- follow again. Separately, reply_to_commenter and respond_to_commenters send
-- a private reply to anyone who EVER commented on the post, with no current
-- follow required, so a post owner the commenter had since blocked could still
-- write to them.
--
-- 1. public.account_blocks: one row per (blocker, blocked). removed_at is set
--    by an unblock and the row is KEPT, so a device still holding an old local
--    list cannot put back a block its owner has since lifted (see 3).
--    Readable by the blocker only. No direct writes: every write is one of the
--    three functions below, so a block row never exists without its follow
--    rows having been removed in the same transaction.
-- 2. account_block_between(a, b): true when either has an active block on the
--    other. Not executable by any API role; it is called only from the
--    security-definer functions here.
-- 3. block_account(p_user_id, p_label, p_legacy, p_decided_at, p_as):
--    records the block and deletes both follow rows (any status) in one
--    transaction. Returns whether the block is active. An account that no
--    longer exists returns false.
--    p_legacy marks a block that was DECIDED EARLIER and is only now being
--    sent: a device's old list, a block made before this was deployed, or
--    one retried after a failed send. It never overrides a decision the
--    server already holds: an active row is left as it is, and a removed
--    row stays removed unless p_decided_at shows the block was made AFTER
--    that removal. Without p_decided_at any recorded decision wins.
--    A block the member makes now (p_legacy false) always applies.
--    unblock_account(p_user_id, p_as): marks the block removed (or records a
--    removed row if there was none). It restores no follow.
--    p_as, on both: the account the instruction belongs to. A queued
--    instruction sent after the device changed account is refused instead
--    of being carried out as someone else.
-- 4. follow_requests_open: also false when a block stands in either direction.
--    follows_insert_requester already calls it, so a new request is refused.
--    The refusal reads like requests being switched off.
-- 5. reply_to_commenter: a blocked pair is an 'invalid recipient', the same
--    error as someone who never commented. respond_to_commenters leaves
--    blocked pairs out.
--
-- NOT membership-gated, deliberately: blocking is a safety control and a
-- lapsed member's blocks must still hold and still be changeable.
-- Account deletion removes a member's rows in both columns (ON DELETE CASCADE
-- from auth.users).
--
-- Deliberately unchanged: add_post_comment, the posts and attachments
-- policies (all require an approved follow, which the block removes and
-- which cannot be re-created while it stands); directory search; anything
-- already delivered. Function signatures, security, search_path and grants
-- of the three replaced functions are kept by CREATE OR REPLACE.
--
-- The three bodies are the production definitions (supabase/schema/
-- functions.json, identical on the local stack by md5) with only the block
-- conjunct added. The guard refuses to run on any other state.

do $b51_pre$
begin
  if to_regclass('public.account_blocks') is not null then
    raise exception 'B-51: account_blocks already exists; nothing was changed';
  end if;
  if (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
        and proname = 'follow_requests_open' and pg_get_function_identity_arguments(oid) = 'target_user_id uuid')
     is distinct from 'dc9b3efa3fde0c39957669ca54f6612e' then
    raise exception 'B-51: follow_requests_open is not in the expected state; nothing was changed';
  end if;
  if (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
        and proname = 'reply_to_commenter'
        and pg_get_function_identity_arguments(oid) = 'p_post_id uuid, p_recipient_user_id uuid, p_body text')
     is distinct from 'e38d002abeec256443064806abf88a4f' then
    raise exception 'B-51: reply_to_commenter is not in the expected state; nothing was changed';
  end if;
  if (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
        and proname = 'respond_to_commenters' and pg_get_function_identity_arguments(oid) = 'p_post_id uuid, p_body text')
     is distinct from 'c52c76032515ee52c53e276dda134078' then
    raise exception 'B-51: respond_to_commenters is not in the expected state; nothing was changed';
  end if;
  if (select with_check from pg_policies where schemaname = 'public' and tablename = 'follows'
        and policyname = 'follows_insert_requester' and cmd = 'INSERT') not like '%follow_requests_open(followed_user_id)%' then
    raise exception 'B-51: follows_insert_requester does not call follow_requests_open; nothing was changed';
  end if;
end $b51_pre$;

create table public.account_blocks (
  blocker_user_id uuid not null references auth.users (id) on delete cascade,
  blocked_user_id uuid not null references auth.users (id) on delete cascade,
  label text check (label is null or char_length(label) <= 80),
  created_at timestamptz not null default now(),
  removed_at timestamptz,
  primary key (blocker_user_id, blocked_user_id),
  constraint account_blocks_not_self check (blocker_user_id <> blocked_user_id)
);
create index account_blocks_blocked_idx on public.account_blocks (blocked_user_id) where removed_at is null;

alter table public.account_blocks enable row level security;
revoke all on table public.account_blocks from public, anon, authenticated;
grant select on table public.account_blocks to authenticated;
create policy account_blocks_select_blocker on public.account_blocks
  as permissive for select to authenticated
  using (blocker_user_id = auth.uid());

create function public.account_block_between(a uuid, b uuid)
 returns boolean
 language sql
 stable security definer
 set search_path to ''
as $function$
  select a is not null and b is not null and exists (
    select 1 from public.account_blocks k
     where k.removed_at is null
       and ((k.blocker_user_id = a and k.blocked_user_id = b)
         or (k.blocker_user_id = b and k.blocked_user_id = a)));
$function$;
revoke all on function public.account_block_between(uuid, uuid) from public, anon, authenticated, service_role;

create function public.block_account(p_user_id uuid, p_label text default null, p_legacy boolean default false,
                                     p_decided_at timestamptz default null, p_as uuid default null)
 returns boolean
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_me uuid := auth.uid();
  v_found boolean := false;
  v_removed timestamptz;
  v_label text := nullif(left(btrim(coalesce(p_label, '')), 80), '');
begin
  if v_me is null then
    raise exception 'not signed in';
  end if;
  if p_as is not null and p_as <> v_me then
    raise exception 'account changed';
  end if;
  if p_user_id is null or p_user_id = v_me then
    raise exception 'invalid account';
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    return false;
  end if;

  select true, k.removed_at into v_found, v_removed
    from public.account_blocks k
   where k.blocker_user_id = v_me and k.blocked_user_id = p_user_id
     for update;

  -- A block decided earlier never overrides a decision the server already
  -- holds, unless it was made after the removal it meets.
  if coalesce(p_legacy, false) and coalesce(v_found, false) then
    if v_removed is null then
      return true;
    end if;
    if p_decided_at is null or least(p_decided_at, now()) <= v_removed then
      return false;
    end if;
  end if;

  insert into public.account_blocks as k (blocker_user_id, blocked_user_id, label)
  values (v_me, p_user_id, v_label)
  on conflict (blocker_user_id, blocked_user_id) do update
    set removed_at = null,
        label = coalesce(excluded.label, k.label),
        created_at = case when k.removed_at is null then k.created_at else now() end;

  delete from public.follows f
   where (f.follower_user_id = v_me and f.followed_user_id = p_user_id)
      or (f.follower_user_id = p_user_id and f.followed_user_id = v_me);

  return true;
end;
$function$;
revoke all on function public.block_account(uuid, text, boolean, timestamptz, uuid) from public, anon;
grant execute on function public.block_account(uuid, text, boolean, timestamptz, uuid) to authenticated;

create function public.unblock_account(p_user_id uuid, p_as uuid default null)
 returns boolean
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare
  v_me uuid := auth.uid();
begin
  if v_me is null then
    raise exception 'not signed in';
  end if;
  if p_as is not null and p_as <> v_me then
    raise exception 'account changed';
  end if;
  if p_user_id is null or p_user_id = v_me then
    raise exception 'invalid account';
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    return true;
  end if;

  insert into public.account_blocks as k (blocker_user_id, blocked_user_id, removed_at)
  values (v_me, p_user_id, now())
  on conflict (blocker_user_id, blocked_user_id) do update
    set removed_at = coalesce(k.removed_at, now());

  return true;
end;
$function$;
revoke all on function public.unblock_account(uuid, uuid) from public, anon;
grant execute on function public.unblock_account(uuid, uuid) to authenticated;

CREATE OR REPLACE FUNCTION public.follow_requests_open(target_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  -- CP-2-R1: the former coalesce(..., true) resolved a MISSING/UNRESOLVED row
  -- PERMISSIVE, opening a contact path into a possible minor by absence. It now
  -- resolves CLOSED. account_directory.follow_requests_enabled is no longer
  -- consulted and joins lookup_enabled as a dead column; both surviving rows
  -- carried the enabled value, so nothing is widened by dropping it.
  -- The permissive literal is deliberately NOT written in this comment: the
  -- acceptance guard greps the source for it, and a comment carrying the pattern
  -- would defeat the check for the rule it explains (U5c-34 / U5d, C-14).
  -- The privacy conjunct is UNCONDITIONAL: the kill switch may relax entitlement,
  -- never child safety.
  -- B-51: nor a block, in either direction. Also unconditional.
  select (select public.enforcement_gate('rpc.follow_requests_open'))
     and public.account_privacy_requests_open(target_user_id)
     and not public.account_block_between(auth.uid(), target_user_id);
$function$;

CREATE OR REPLACE FUNCTION public.reply_to_commenter(p_post_id uuid, p_recipient_user_id uuid, p_body text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_owner uuid;
  v_ok boolean;
begin
  if not public.enforcement_gate('rpc.reply_to_commenter') then
    raise exception 'not permitted';
  end if;
  if p_body is null or btrim(p_body) = '' then
    return;
  end if;

  select owner_user_id into v_owner
  from public.posts
  where id = p_post_id;

  if v_owner is null then
    raise exception 'post not found';
  end if;

  if auth.uid() <> v_owner then
    raise exception 'owner only';
  end if;

  select exists (
    select 1
    from public.post_comments c
    where c.post_id = p_post_id
      and c.owner_user_id = v_owner
      and c.author_user_id = p_recipient_user_id
      and c.author_user_id <> v_owner
  ) into v_ok;

  -- B-51: a blocked pair reads exactly like someone who never commented.
  if not v_ok or public.account_block_between(v_owner, p_recipient_user_id) then
    raise exception 'invalid recipient';
  end if;

  insert into public.post_comments (post_id, owner_user_id, author_user_id, recipient_user_id, body)
  values (p_post_id, v_owner, v_owner, p_recipient_user_id, p_body);
end;
$function$;

CREATE OR REPLACE FUNCTION public.respond_to_commenters(p_post_id uuid, p_body text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_owner uuid;
begin
  if not public.enforcement_gate('rpc.respond_to_commenters') then
    raise exception 'not permitted';
  end if;
  if p_body is null or btrim(p_body) = '' then
    return;
  end if;

  select owner_user_id into v_owner
  from public.posts
  where id = p_post_id;

  if v_owner is null then
    raise exception 'post not found';
  end if;

  if auth.uid() <> v_owner then
    raise exception 'owner only';
  end if;

  insert into public.post_comments (post_id, owner_user_id, author_user_id, recipient_user_id, body)
  select
    p_post_id,
    v_owner,
    v_owner,
    c.author_user_id,
    p_body
  from (
    select distinct c.author_user_id
    from public.post_comments c
    where c.post_id = p_post_id
      and c.owner_user_id = v_owner
      and c.author_user_id <> v_owner
      -- B-51: nobody in a blocked pair with the owner.
      and not public.account_block_between(v_owner, c.author_user_id)
  ) c;
end;
$function$;
-- B-51 READBACK
do $b51_post$
begin
  if to_regclass('public.account_blocks') is null
     or (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
          and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
          and strpos(prosrc, 'account_block_between') > 0) <> 3
     or has_function_privilege('authenticated', 'public.account_block_between(uuid, uuid)', 'execute')
     or has_function_privilege('anon', 'public.block_account(uuid, text, boolean, timestamptz, uuid)', 'execute')
     or not has_function_privilege('authenticated', 'public.block_account(uuid, text, boolean, timestamptz, uuid)', 'execute')
     or not has_function_privilege('authenticated', 'public.unblock_account(uuid, uuid)', 'execute')
     or has_table_privilege('authenticated', 'public.account_blocks', 'insert')
     or not (select relrowsecurity from pg_class where oid = 'public.account_blocks'::regclass) then
    raise exception 'B-51: not applied as intended; rolled back';
  end if;
end $b51_post$;
COMMIT;
select
  case when to_regclass('public.account_blocks') is not null
        and (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
              and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
              and strpos(prosrc, 'account_block_between') > 0) = 3
       then 'applied' else 'NOT APPLIED' end as result,
  (select count(*) from public.account_blocks) as block_rows,
  (select count(*) from public.follows) as follows,
  (select count(*) from public.post_comments) as comments;
