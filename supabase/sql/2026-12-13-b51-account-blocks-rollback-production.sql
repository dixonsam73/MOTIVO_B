-- B-51 ROLLBACK. NOT RUN. Restores the three functions to their bodies before
-- B-51 (production's, from supabase/schema/functions.json).
--
-- THIS LEAVES BLOCKING DEGRADED, NOT WHOLE. After it:
--   still true:  the member's blocks are kept and still reach their other
--                devices; a new block still removes both follows; the app
--                still hides the blocked person's requests, comments and
--                posts on the member's devices; a blocked person still has
--                no access to shared posts (that needs an approved follow).
--   no longer:   the SERVER refusing a new follow request across a block,
--                and refusing a private reply across a block. A blocked
--                person can ask to follow again (the member's devices hide
--                the request, so it cannot be approved by accident), and a
--                post owner can send a private reply to a commenter who
--                blocked them (stored on the server, hidden in the app).
-- Use it only if one of the three functions is itself failing for members.
-- Put enforcement back as soon as the cause is fixed, with
-- 2026-12-13-b51-account-blocks-reenforce-production.sql, which also removes
-- follow rows that appeared across a block meanwhile.
-- It KEEPS public.account_blocks, its rows and block_account /
-- unblock_account. The apply script cannot be run again afterwards (its
-- guard refuses an existing table); the re-enforce script is the way back.
-- Run: supabase db query --linked -f supabase/sql/2026-12-13-b51-account-blocks-rollback-production.sql
-- Expect the final row: rolled back | <block rows kept>
-- The exit code is 0 even on failure: read the response.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='60s';
do $b51_rollback_guard$
begin
  if (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
       and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
       and strpos(prosrc, 'account_block_between') > 0) <> 3 then
    raise exception 'B-51 rollback: the three functions are not in the B-51 state; nothing was changed';
  end if;
end $b51_rollback_guard$;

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
  select (select public.enforcement_gate('rpc.follow_requests_open'))
     and public.account_privacy_requests_open(target_user_id);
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

  if not v_ok then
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
  ) c;
end;
$function$;

do $b51_rollback_post$
begin
  if (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace and proname = 'follow_requests_open') <> 'dc9b3efa3fde0c39957669ca54f6612e'
     or (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace and proname = 'reply_to_commenter') <> 'e38d002abeec256443064806abf88a4f'
     or (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace and proname = 'respond_to_commenters') <> 'c52c76032515ee52c53e276dda134078' then
    raise exception 'B-51 rollback: a function did not return to its previous body; rolled back';
  end if;
end $b51_rollback_post$;
COMMIT;
select
  case when (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
              and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
              and strpos(prosrc, 'account_block_between') > 0) = 0
       then 'rolled back' else 'NOT ROLLED BACK' end as result,
  (select count(*) from public.account_blocks) as block_rows_kept;
