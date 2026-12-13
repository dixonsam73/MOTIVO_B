#!/usr/bin/env bash
#
# B-51, blocking follows the account — verification on PRODUCTION, after the
# apply. Run once, by hand, with Samuel's approval (given 2026-12-13).
#
#   ./supabase/tests/b51/verify-production.sh
#
# Three disposable members are made, used and removed. Every assertion about
# access goes through PostgREST with that member's own session, so the
# policies and grants are what is tested. `supabase db query --linked` (which
# bypasses RLS) is used only to build fixtures, to read back what happened,
# and to remove everything afterwards. Nothing belonging to a real account is
# read or changed; the final check is that the row counts are back where they
# started.
#
# The admin key is read from the CLI into memory for creating and deleting the
# three sign-ins. It is never printed or written to disk. No user id is
# printed.
set -uo pipefail
cd "$(dirname "$0")/../../.."

REF=$(cat supabase/.temp/project-ref)
API="https://$REF.supabase.co"
AK=$(plutil -extract SUPABASE_ANON_KEY raw MOTIVO/Info.plist)
SR=$(supabase projects api-keys --project-ref "$REF" -o json 2>/dev/null | jq -r '.[] | select(.name=="service_role") | .api_key')
[ "${#AK}" -gt 100 ] && [ "${#SR}" -gt 100 ] || { echo "keys not available" >&2; exit 2; }

PASS=0; FAIL=0
is() { if [ "$2" = "$3" ]; then PASS=$((PASS+1)); echo "PASS $1  $4"; else FAIL=$((FAIL+1)); echo "FAIL $1  $4  (got '$2', want '$3')"; fi; }

TMP=$(mktemp -d); RESP="$TMP/resp"
# One value back from a file of SQL (every statement runs; the last one's first column is read).
sqlf() { supabase db query --linked -f "$1" 2>/dev/null | jq -r '.rows[0] | to_entries[0].value // empty' 2>/dev/null; }
sql()  { printf '%s\n' "$1" > "$TMP/q.sql"; sqlf "$TMP/q.sql"; }

RUN=$(openssl rand -hex 4); PW="b51-$(openssl rand -hex 12)"
UIDS=()
mkuser()   { curl -s -X POST "$API/auth/v1/admin/users" -H "apikey: $SR" -H "Authorization: Bearer $SR" -H 'Content-Type: application/json' \
               -d "$(jq -nc --arg e "$1" --arg p "$PW" '{email:$e,password:$p,email_confirm:true}')" | jq -r '.id'; }
tokenfor() { curl -s -X POST "$API/auth/v1/token?grant_type=password" -H "apikey: $AK" -H 'Content-Type: application/json' \
               -d "$(jq -nc --arg e "$1" --arg p "$PW" '{email:$e,password:$p}')" | jq -r '.access_token'; }

cleanup() {
  local list="" u
  for u in "${UIDS[@]:-}"; do [ -n "$u" ] && list="$list${list:+,}'$u'"; done
  if [ -n "$list" ]; then
    sql "BEGIN;
      delete from public.post_comments where owner_user_id in ($list) or author_user_id in ($list) or recipient_user_id in ($list);
      delete from public.connected_attachments where sender_user_id in ($list) or recipient_user_id in ($list);
      delete from public.posts where owner_user_id in ($list);
      delete from public.follows where follower_user_id in ($list) or followed_user_id in ($list);
      delete from public.account_blocks where blocker_user_id in ($list) or blocked_user_id in ($list);
      delete from public.membership where user_id in ($list);
      delete from public.membership_binding where user_id in ($list);
      delete from public.shadow_enforcement_stat where user_id in ($list);
      delete from public.account_directory where user_id in ($list);
      delete from public.account_privacy where user_id in ($list);
      COMMIT;
      select 'cleaned';" >/dev/null
    for u in "${UIDS[@]}"; do
      curl -s -o /dev/null -X DELETE "$API/auth/v1/admin/users/$u" -H "apikey: $SR" -H "Authorization: Bearer $SR"
    done
  fi
  AFTER=$(sql "select (select count(*) from auth.users)||'|'||(select count(*) from public.follows)||'|'||(select count(*) from public.post_comments)||'|'||(select count(*) from public.account_blocks)||'|'||(select count(*) from public.account_directory where account_id like 'b51%')||'|'||(select count(*) from public.membership where original_transaction_id like 'b51-%');")
  is Z-1 "$AFTER" "$BEFORE|0|0" "production is back to its starting counts, with no test row left (accounts|follows|comments|blocks, then test directory and membership rows)"
  rm -rf "$TMP"
  echo "---- $PASS passed, $FAIL failed"
}

BEFORE=$(sql "select (select count(*) from auth.users)||'|'||(select count(*) from public.follows)||'|'||(select count(*) from public.post_comments)||'|'||(select count(*) from public.account_blocks);")
case "$BEFORE" in *"|"*"|"*"|"*) ;; *) echo "could not read production: '$BEFORE'" >&2; rm -rf "$TMP"; exit 2;; esac
echo "starting counts (accounts|follows|comments|blocks): $BEFORE"
trap cleanup EXIT

member() {  # $1 label -> uid in $REPLY
  local u; u=$(mkuser "b51-$1-$RUN@b51-test.invalid")
  case "$u" in ????????-????-????-????-????????????) ;; *) echo "could not create test member $1" >&2; exit 2;; esac
  UIDS+=("$u"); REPLY=$u
}
member a; A=$REPLY; member b; B=$REPLY; member c; C=$REPLY
PA=$(uuidgen | tr 'A-F' 'a-f'); PB=$(uuidgen | tr 'A-F' 'a-f')

# Fixtures: three adult, entitled members. A and B follow each other; C and A follow each other.
fx="BEGIN;"
for pair in "a:$A" "b:$B" "c:$C"; do
  l=${pair%%:*}; u=${pair#*:}
  fx="$fx
    insert into public.account_privacy (user_id, age_band, lookup_enabled, lookup_set_under_band, follow_requests_enabled, follow_requests_set_under_band)
      values ('$u','band_18_plus',true,'band_18_plus',true,'band_18_plus');
    insert into public.account_directory (user_id, account_id, display_name, lookup_enabled, follow_requests_enabled)
      values ('$u','b51$l$RUN','B51 test $l (delete)',true,true);
    insert into public.membership_binding (user_id) values ('$u') on conflict do nothing;
    insert into public.membership (user_id, environment, original_transaction_id, product_id, apple_status,
        renewal_date, renewal_info_signed_date, binding_method, bound_at)
      values ('$u','Sandbox','b51-$RUN-$l','etudes.connected.monthly',1, now() + interval '20 days', now(), 'purchase', now());"
done
fx="$fx
  insert into public.follows (follower_user_id, followed_user_id, status) values
    ('$B','$A','approved'), ('$A','$B','approved'), ('$C','$A','approved'), ('$A','$C','approved');
  COMMIT;
  select 'fixtures';"
is S-0 "$(sql "$fx")" fixtures "three disposable members exist, with A and B following each other"

TA=$(tokenfor "b51-a-$RUN@b51-test.invalid"); TA2=$(tokenfor "b51-a-$RUN@b51-test.invalid")
TB=$(tokenfor "b51-b-$RUN@b51-test.invalid"); TC=$(tokenfor "b51-c-$RUN@b51-test.invalid")
for t in "$TA" "$TA2" "$TB" "$TC"; do [ "${#t}" -gt 100 ] || { echo "no session for a test member" >&2; exit 2; }; done

rpc()  { curl -s -o "$RESP" -w '%{http_code}' -X POST "$API/rest/v1/rpc/$2" -H "apikey: $AK" -H "Authorization: Bearer $1" -H 'Content-Type: application/json' -d "$3"; }
rpcv() { rpc "$@" >/dev/null; cat "$RESP"; }
get()  { curl -s "$API/rest/v1/$2" -H "apikey: $AK" -H "Authorization: Bearer $1"; }
post() { curl -s -o "$RESP" -w '%{http_code}' -X POST "$API/rest/v1/$2" -H "apikey: $AK" -H "Authorization: Bearer $1" -H 'Content-Type: application/json' -H 'Prefer: return=minimal' -d "$3"; }
ok()   { case "$1" in 2??) echo ok;; *) echo refused;; esac; }
block()    { rpcv "$1" block_account "$(jq -nc --arg u "$2" --arg l "$3" '{p_user_id:$u,p_label:$l}')"; }
unblock()  { rpcv "$1" unblock_account "$(jq -nc --arg u "$2" '{p_user_id:$u}')"; }
isopen()   { rpcv "$1" follow_requests_open "$(jq -nc --arg u "$2" '{target_user_id:$u}')"; }
mkpost()   { post "$1" posts "$(jq -nc --arg i "$2" --arg o "$3" '{id:$i,owner_user_id:$o,is_public:true,title:"b51 test (delete)"}')"; }
comment()  { rpc "$1" add_post_comment "$(jq -nc --arg p "$2" --arg b "$3" '{p_post_id:$p,p_body:$b}')"; }
reply()    { rpc "$1" reply_to_commenter "$(jq -nc --arg p "$2" --arg r "$3" --arg b "$4" '{p_post_id:$p,p_recipient_user_id:$r,p_body:$b}')"; }
respond()  { rpc "$1" respond_to_commenters "$(jq -nc --arg p "$2" --arg b "$3" '{p_post_id:$p,p_body:$b}')"; }
request()  { post "$1" follows "$(jq -nc --arg a "$2" --arg b "$3" '{follower_user_id:$a,followed_user_id:$b,status:"requested"}')"; }
# Read back as postgres: how many follow rows of a status between two members, and replies received.
frow()     { sql "select count(*) from public.follows where follower_user_id='$1' and followed_user_id='$2' and status='$3';"; }
recv()     { sql "select count(*) from public.post_comments where post_id='$1' and author_user_id='$2' and recipient_user_id='$3';"; }

# ---- before the block
is S-1 "$(ok "$(mkpost "$TA" "$PA" "$A")")" ok "A shares a post"
is S-2 "$(ok "$(mkpost "$TB" "$PB" "$B")")" ok "B shares a post"
is S-3 "$(ok "$(comment "$TB" "$PA" "from B")")" ok "B comments on A's post"
is S-4 "$(ok "$(comment "$TC" "$PA" "from C")")" ok "C comments on A's post"
is S-5 "$(ok "$(comment "$TA" "$PB" "from A")")" ok "A comments on B's post"
is S-6 "$(get "$TB" "posts?select=id&id=eq.$PA" | jq 'length')" 1 "control: B can read A's shared post"
is S-7 "$(ok "$(reply "$TA" "$PA" "$B" "control reply")")" ok "control: A can privately reply to B before the block"
is S-8 "$(isopen "$TB" "$A")" true "control: to B, A is open to requests"

# ---- the table and helper are closed
is W-1 "$(ok "$(post "$TA" account_blocks "$(jq -nc --arg a "$A" --arg b "$C" '{blocker_user_id:$a,blocked_user_id:$b}')")")" refused "a member cannot insert a block row directly"
is W-2 "$(ok "$(rpc "$TA" account_block_between "$(jq -nc --arg a "$A" --arg b "$B" '{a:$a,b:$b}')")")" refused "the helper is not callable by a member"
is W-3 "$(ok "$(curl -s -o /dev/null -w '%{http_code}' -X POST "$API/rest/v1/rpc/block_account" -H "apikey: $AK" -H 'Content-Type: application/json' -d "$(jq -nc --arg u "$B" '{p_user_id:$u}')")")" refused "signed out, block_account is refused"

# ---- A blocks B
is B-1 "$(block "$TA" "$B" "B51 test b")" true "A blocks B: the server answers that the block is active"
is B-2 "$(frow "$B" "$A" approved)$(frow "$A" "$B" approved)" 00 "both follows between A and B were removed"
is B-3 "$(get "$TA2" "account_blocks?select=blocked_user_id,label&removed_at=is.null" | jq -r --arg b "$B" 'if length == 1 and .[0].blocked_user_id == $b and .[0].label == "B51 test b" then "listed" else "not listed" end')" listed "A's second session (another device) reads the block"
is B-4 "$(get "$TB" "account_blocks?select=blocked_user_id" | jq 'length')" 0 "B cannot see that A blocked them"

# ---- across the block
is X-1 "$(get "$TB" "posts?select=id&id=eq.$PA" | jq 'length')" 0 "B can no longer read A's shared post"
c=$(request "$TB" "$B" "$A")
is R-1 "$(ok "$c")" refused "B's new follow request to A is refused"
# What the app's handling depends on (FollowStore treats 401/403 as "not accepting requests").
echo "INFO R-1  refused follow answers HTTP $c, $(jq -r '"code " + (.code // "?") + ": " + ((.message // "?") | .[0:80])' "$RESP" 2>/dev/null)"
is R-1b "$c" 403 "and with the status the app reads as 'not accepting follow requests'"
is R-2 "$(ok "$(request "$TA" "$A" "$B")")" refused "A's request to B is refused too"
is R-3 "$(isopen "$TB" "$A")" false "to B, A now looks closed to requests"
is R-4 "$(frow "$B" "$A" requested)$(frow "$A" "$B" requested)" 00 "no request row exists either way"
b0=$(recv "$PA" "$A" "$B")
c=$(reply "$TA" "$PA" "$B" "blocker to blocked")
is P-1 "$(ok "$c")" refused "A cannot privately reply to B across the block"
echo "INFO P-1  refused reply answers HTTP $c, $(jq -r '"code " + (.code // "?") + ": " + ((.message // "?") | .[0:80])' "$RESP" 2>/dev/null)"
is P-2 "$(grep -c 'invalid recipient' "$RESP")" 1 "and the refusal is the ordinary 'invalid recipient'"
c=$(reply "$TB" "$PB" "$A" "blocked to blocker")
is P-3 "$(ok "$c")" refused "B cannot privately reply to A, a past commenter on B's post"
c0=$(recv "$PA" "$A" "$C")
is P-4 "$(ok "$(respond "$TA" "$PA" "to everyone")")" ok "A's reply to all commenters succeeds"
is P-5 "$(recv "$PA" "$A" "$B")" "$b0" "but B received nothing"
is P-6 "$(recv "$PA" "$A" "$C")" "$((c0+1))" "and C, not blocked, received it"

# ---- the unrelated member
is C-1 "$(frow "$C" "$A" approved)$(frow "$A" "$C" approved)" 11 "C's follows with A are untouched"
is C-2 "$(get "$TC" "posts?select=id&id=eq.$PA" | jq 'length')" 1 "C still reads A's shared post"
is C-3 "$(ok "$(comment "$TC" "$PA" "from C again")")" ok "C can still comment"
is C-4 "$(ok "$(reply "$TA" "$PA" "$C" "to C")")" ok "A can still privately reply to C"
is C-5 "$(isopen "$TC" "$B")" true "to C, B is open to requests"
is C-6 "$(ok "$(request "$TC" "$C" "$B")")" ok "and C's new follow request to B goes through"
is C-7 "$(get "$TC" "account_blocks?select=blocked_user_id" | jq 'length')" 0 "C sees no block rows"

# ---- unblock, from A's second session
is U-1 "$(unblock "$TA2" "$B")" true "A unblocks B from the other session"
is U-2 "$(get "$TA" "account_blocks?select=blocked_user_id&removed_at=is.null" | jq 'length')" 0 "the first session no longer lists B as blocked"
is U-3 "$(frow "$B" "$A" approved)$(frow "$A" "$B" approved)" 00 "unblocking restores no follow"
is U-4 "$(isopen "$TB" "$A")" true "to B, A is open to requests again"
is U-5 "$(ok "$(request "$TB" "$B" "$A")")" ok "B can ask to follow A again"
is U-6 "$(frow "$B" "$A" requested)" 1 "and it is a request waiting for approval, not a follow"
