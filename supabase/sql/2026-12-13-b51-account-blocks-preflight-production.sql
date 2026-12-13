-- B-51 preflight. READ ONLY: one SELECT over the catalogs and three counts.
-- Run: supabase db query --linked -f supabase/sql/2026-12-13-b51-account-blocks-preflight-production.sql
-- Every column must read as noted for the apply script's guard to pass.
-- No user id is selected.
select
  to_regclass('public.account_blocks') is null as table_absent,                        -- true
  (select count(*) from pg_proc where pronamespace = 'public'::regnamespace
     and proname in ('block_account', 'unblock_account', 'account_block_between')) as new_functions_present, -- 0
  (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
     and proname = 'follow_requests_open' and pg_get_function_identity_arguments(oid) = 'target_user_id uuid')
     = 'dc9b3efa3fde0c39957669ca54f6612e' as follow_requests_open_as_expected,          -- true
  (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
     and proname = 'reply_to_commenter'
     and pg_get_function_identity_arguments(oid) = 'p_post_id uuid, p_recipient_user_id uuid, p_body text')
     = 'e38d002abeec256443064806abf88a4f' as reply_to_commenter_as_expected,            -- true
  (select md5(prosrc) from pg_proc where pronamespace = 'public'::regnamespace
     and proname = 'respond_to_commenters' and pg_get_function_identity_arguments(oid) = 'p_post_id uuid, p_body text')
     = 'c52c76032515ee52c53e276dda134078' as respond_to_commenters_as_expected,         -- true
  (select with_check like '%follow_requests_open(followed_user_id)%' from pg_policies
    where schemaname = 'public' and tablename = 'follows'
      and policyname = 'follows_insert_requester' and cmd = 'INSERT') as follow_policy_calls_it, -- true
  (select with_check like '%status = ''approved''%' or with_check like '%approved%' from pg_policies
    where schemaname = 'public' and tablename = 'connected_attachments' and cmd = 'INSERT' limit 1) as attachment_insert_needs_approved_follow, -- true
  (select enforcement_enabled from public.membership_control) as enforcement_on,        -- true
  (select count(*) from public.follows) as follows,
  (select count(*) from public.post_comments) as comments,
  (select count(*) from auth.users) as accounts;
