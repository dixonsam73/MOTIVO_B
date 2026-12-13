-- B-51 RE-ENFORCE. NOT RUN. For use only after the B-51 rollback: puts the
-- block check back into follow_requests_open, reply_to_commenter and
-- respond_to_commenters (the bodies are the migration's, verbatim), then
-- removes any follow row that appeared across an active block while the
-- check was off. It cannot take back a private reply sent in that time.
-- Run: supabase db query --linked -f supabase/sql/2026-12-13-b51-account-blocks-reenforce-production.sql
-- Expect the final row: enforced | <follow rows removed> | <active blocks>
-- The exit code is 0 even on failure: read the response.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='60s';
do $b51_reenforce_guard$
begin
  if to_regclass('public.account_blocks') is null
     or to_regprocedure('public.account_block_between(uuid, uuid)') is null
     or (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
          and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
          and strpos(prosrc, 'account_block_between') > 0) <> 0 then
    raise exception 'B-51 re-enforce: not in the rolled-back state; nothing was changed';
  end if;
end $b51_reenforce_guard$;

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

create temporary table b51_reenforce_removed on commit drop as
with gone as (
  delete from public.follows f
   using public.account_blocks k
   where k.removed_at is null
     and ((f.follower_user_id = k.blocker_user_id and f.followed_user_id = k.blocked_user_id)
       or (f.follower_user_id = k.blocked_user_id and f.followed_user_id = k.blocker_user_id))
  returning 1
)
select count(*)::int as n from gone;

do $b51_reenforce_post$
begin
  if (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
       and proname in ('follow_requests_open', 'reply_to_commenter', 'respond_to_commenters')
       and strpos(prosrc, 'account_block_between') > 0) <> 3 then
    raise exception 'B-51 re-enforce: not applied as intended; rolled back';
  end if;
end $b51_reenforce_post$;
create temporary table b51_reenforce_result on commit preserve rows as select n from b51_reenforce_removed;
COMMIT;
select 'enforced' as result, (select n from b51_reenforce_result) as follow_rows_removed,
       (select count(*) from public.account_blocks where removed_at is null) as active_blocks;
