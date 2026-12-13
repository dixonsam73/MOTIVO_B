#!/usr/bin/env bash
#
# B-51, blocking follows the account — rehearsal on the LOCAL stack only.
#
#   ./supabase/tests/b51/rehearse.sh
#
# Every assertion about access goes through PostgREST with a real member
# session, so the policies and function grants are what is tested. SQL as
# postgres is used only to build fixtures and to read back what happened.
# Membership enforcement is switched ON for the run, as in production, and put
# back on exit. Every user and row made here is removed on every exit path.
#
# What this cannot show: production's own rows, or the app.
set -uo pipefail
cd "$(dirname "$0")/../../.."
source supabase/tests/u2/lib.sh
source supabase/tests/u4/lib.sh
set +e

MIG=supabase/migrations/20261213120000_b51_account_blocks.sql
APPLY=supabase/sql/2026-12-13-b51-account-blocks-apply-production.sql
ROLLBACK=supabase/sql/2026-12-13-b51-account-blocks-rollback-production.sql

PASS=0; FAIL=0
is() { if [ "$2" = "$3" ]; then PASS=$((PASS+1)); echo "PASS $1  $4"; else FAIL=$((FAIL+1)); echo "FAIL $1  $4  (got '$2', want '$3')"; fi; }
has_text() { case "$2" in *"$3"*) is "$1" yes yes "$4";; *) is "$1" "$(printf '%s' "$2" | tail -c 300)" "$3" "$4";; esac; }
txn() { docker exec -i "$DB" psql -U postgres -d postgres -At -q 2>&1; }
sq() { psq "$1" >/dev/null; }

[ "$(psq "select to_regclass('public.account_blocks') is not null;")" = t ] || { echo "the stack does not hold the migration: supabase migration up --local"; exit 1; }

body=$(sed -n '/^SET LOCAL statement_timeout/,/^-- B-51 READBACK/p' "$APPLY" | sed '1d;$d')
is V-1 "$(printf '%s\n' "$body" | diff -q - "$MIG" >/dev/null 2>&1 && echo same || echo different)" same "the production apply body is the migration verbatim"

# ---- guards and rollback, each in a transaction that is rolled back
out=$( { echo 'BEGIN;'; cat "$MIG"; echo 'ROLLBACK;'; } | txn)
has_text G-1 "$out" "account_blocks already exists; nothing was changed" "a second run is refused"
rb=$(sed -n '/^BEGIN;/,/^COMMIT;/p' "$ROLLBACK" | sed '1d;$d')
out=$( { echo 'BEGIN;'; printf '%s\n' "$rb"
         echo "select 'fn:'||proname||':'||md5(prosrc) from pg_proc where pronamespace='public'::regnamespace and proname in ('follow_requests_open','reply_to_commenter','respond_to_commenters') order by 1;"
         echo "select 'rpcs:'||count(*) from pg_proc where pronamespace='public'::regnamespace and proname in ('block_account','unblock_account','account_block_between');"
         echo "select 'table:'||(to_regclass('public.account_blocks') is not null);"
         echo 'ROLLBACK;'; } | txn)
has_text G-2 "$out" "fn:follow_requests_open:dc9b3efa3fde0c39957669ca54f6612e" "rollback restores follow_requests_open exactly"
has_text G-3 "$out" "fn:reply_to_commenter:e38d002abeec256443064806abf88a4f" "rollback restores reply_to_commenter exactly"
has_text G-4 "$out" "fn:respond_to_commenters:c52c76032515ee52c53e276dda134078" "rollback restores respond_to_commenters exactly"
has_text G-5 "$out" "rpcs:3" "rollback keeps block_account, unblock_account and the helper"
has_text G-6 "$out" "table:true" "and keeps the table and its rows"
RE="$(dirname "$ROLLBACK")/2026-12-13-b51-account-blocks-reenforce-production.sql"
re=$(sed -n '/^BEGIN;/,/^COMMIT;/p' "$RE" | sed '1d;$d' | grep -v '^create temporary table b51_reenforce_result')
want=$(psq "select string_agg(proname||':'||md5(prosrc), ',' order by proname) from pg_proc where pronamespace='public'::regnamespace and proname in ('follow_requests_open','reply_to_commenter','respond_to_commenters');")
out=$( { echo 'BEGIN;'; printf '%s\n' "$rb" "$re"
         echo "select 'fns:'||string_agg(proname||':'||md5(prosrc), ',' order by proname) from pg_proc where pronamespace='public'::regnamespace and proname in ('follow_requests_open','reply_to_commenter','respond_to_commenters');"
         echo 'ROLLBACK;'; } | txn)
has_text G-8 "$out" "fns:$want" "re-enforce after a rollback gives back the B-51 functions exactly"
out=$( { echo 'BEGIN;'; printf '%s\n' "$re"; echo 'ROLLBACK;'; } | txn)
has_text G-9 "$out" "not in the rolled-back state; nothing was changed" "re-enforce is refused unless rolled back"
out=$( { echo 'BEGIN;'; printf '%s\n' "$rb" "$rb"; echo 'ROLLBACK;'; } | txn)
has_text G-7 "$out" "not in the B-51 state; nothing was changed" "a second rollback is refused"

# ---- fixtures
ENF_WAS=$(psq "select enforcement_enabled from public.membership_control;")
RUN=$(openssl rand -hex 4)
UIDS=()
cleanup() {
  sq "update public.membership_control set enforcement_enabled = '$ENF_WAS'::boolean;"
  for u in "${UIDS[@]:-}"; do
    [ -n "$u" ] || continue
    sq "delete from public.post_comments where owner_user_id='$u' or author_user_id='$u' or recipient_user_id='$u';
        delete from public.connected_attachments where sender_user_id='$u' or recipient_user_id='$u';
        delete from public.posts where owner_user_id='$u';
        delete from public.follows where follower_user_id='$u' or followed_user_id='$u';
        delete from public.account_blocks where blocker_user_id='$u' or blocked_user_id='$u';
        delete from public.membership where user_id='$u'; delete from public.membership_binding where user_id='$u';
        delete from public.shadow_enforcement_stat where user_id='$u';
        delete from public.account_directory where user_id='$u'; delete from public.account_privacy where user_id='$u';"
    curl -s -o /dev/null -X DELETE "$API/auth/v1/admin/users/$u" -H "apikey: $SR" -H "Authorization: Bearer $SR"
  done
}
trap cleanup EXIT

member() {  # $1 label, $2 entitled 0/1 -> uid in $REPLY
  local u; u=$(mkuser "b51-$1-$RUN")
  case "$u" in ????????-????-????-????-????????????) ;; *) echo "could not create user $1: $u" >&2; exit 2;; esac
  UIDS+=("$u")
  sq "insert into public.account_privacy (user_id, age_band, lookup_enabled, lookup_set_under_band, follow_requests_enabled, follow_requests_set_under_band)
      values ('$u','band_18_plus',true,'band_18_plus',true,'band_18_plus');
      insert into public.account_directory (user_id, account_id, display_name, lookup_enabled, follow_requests_enabled)
      values ('$u','b51$1$RUN','B51 $1',true,true);"
  if [ "$2" = 1 ]; then
    sq "insert into public.membership_binding (user_id) values ('$u') on conflict do nothing;
        insert into public.membership (user_id, environment, original_transaction_id, product_id, apple_status,
          renewal_date, renewal_info_signed_date, binding_method, bound_at)
        values ('$u','Sandbox','b51-$RUN-$1','etudes.connected.monthly',1, now() + interval '20 days', now(), 'purchase', now());"
  fi
  REPLY=$u
}
# A blocks B. C is a bystander who also commented. L is a lapsed member. G is deleted later.
member a 1; A=$REPLY; member b 1; B=$REPLY; member c 1; C=$REPLY; member l 0; L=$REPLY; member g 1; G=$REPLY
sq "update public.membership_control set enforcement_enabled = true;"
is E-0 "$(psq "select enforcement_enabled from public.membership_control;")" t "membership enforcement is ON, as in production (was: $ENF_WAS)"
TA=$(tokenfor "b51-a-$RUN"); TA2=$(tokenfor "b51-a-$RUN"); TB=$(tokenfor "b51-b-$RUN"); TC=$(tokenfor "b51-c-$RUN"); TL=$(tokenfor "b51-l-$RUN"); TG=$(tokenfor "b51-g-$RUN")
for t in "$TA" "$TA2" "$TB" "$TC" "$TL" "$TG"; do [ "${#t}" -gt 100 ] || { echo "no session token" >&2; exit 2; }; done
is E-1 "$([ "$TA" != "$TA2" ] && echo two || echo one)" two "A has two separate sessions (two signed-in devices)"

RESP=$(mktemp)
rpc()  { curl -s -o "$RESP" -w '%{http_code}' -X POST "$API/rest/v1/rpc/$2" -H "apikey: $AK" -H "Authorization: Bearer $1" -H 'Content-Type: application/json' -d "$3"; }
rpcv() { rpc "$@" >/dev/null; cat "$RESP"; }
get()  { curl -s "$API/rest/v1/$2" -H "apikey: $AK" -H "Authorization: Bearer $1"; }
post() { curl -s -o "$RESP" -w '%{http_code}' -X POST "$API/rest/v1/$2" -H "apikey: $AK" -H "Authorization: Bearer $1" -H 'Content-Type: application/json' -H 'Prefer: return=minimal' -d "$3"; }
ok()   { case "$1" in 2??) echo ok;; *) echo refused;; esac; }
follows() { psq "select count(*) from public.follows where follower_user_id='$1' and followed_user_id='$2' and status='$3';"; }
# JSON is built by jq inside functions: bash 3.2 mangles \" inside "$( )".
jblock()   { jq -nc --arg u "$1" --arg l "${2:-}" --argjson g "${3:-false}" '{p_user_id:$u,p_legacy:$g} + (if $l == "" then {} else {p_label:$l} end)'; }
block()    { rpcv "$1" block_account "$(jblock "$2" "${3:-}" "${4:-false}")"; }
unblock()  { rpcv "$1" unblock_account "$(jq -nc --arg u "$2" '{p_user_id:$u}')"; }
isopen()   { rpcv "$1" follow_requests_open "$(jq -nc --arg u "$2" '{target_user_id:$u}')"; }
mkpost()   { post "$1" posts "$(jq -nc --arg i "$2" --arg o "$3" '{id:$i,owner_user_id:$o,is_public:true,title:"b51"}')"; }
comment()  { rpc "$1" add_post_comment "$(jq -nc --arg p "$2" --arg b "$3" '{p_post_id:$p,p_body:$b}')"; }
reply()    { rpc "$1" reply_to_commenter "$(jq -nc --arg p "$2" --arg r "$3" --arg b "$4" '{p_post_id:$p,p_recipient_user_id:$r,p_body:$b}')"; }
respond()  { rpc "$1" respond_to_commenters "$(jq -nc --arg p "$2" --arg b "$3" '{p_post_id:$p,p_body:$b}')"; }
follow()   { post "$1" follows "$(jq -nc --arg a "$2" --arg b "$3" --arg s "$4" '{follower_user_id:$a,followed_user_id:$b,status:$s}')"; }
request()  { follow "$1" "$2" "$3" requested; }
attach()   { local asset; asset=$(uuidgen | tr 'A-F' 'a-f')
             post "$1" connected_attachments "$(jq -nc --arg a "$asset" --arg s "$2" --arg r "$3" '{asset_id:$a,sender_user_id:$s,recipient_user_id:$r,storage_path:("users/"+$s+"/connected/"+$a+".pdf"),filename:"b51.pdf",byte_count:10}')"; }
comments() { psq "select count(*) from public.post_comments where post_id='$1' and author_user_id='$2' and recipient_user_id='$3';"; }

# Existing relationships: B follows A and A follows B (approved both ways); C follows A and B.
sq "insert into public.follows (follower_user_id, followed_user_id, status) values
      ('$B','$A','approved'), ('$A','$B','approved'), ('$C','$A','approved'), ('$C','$B','approved'), ('$A','$C','approved');"
PA=$(uuidgen | tr 'A-F' 'a-f'); PB=$(uuidgen | tr 'A-F' 'a-f')
is S-1 "$(ok "$(mkpost "$TA" "$PA" "$A")")" ok "A shares a post"
is S-2 "$(ok "$(mkpost "$TB" "$PB" "$B")")" ok "B shares a post"
is S-3 "$(ok "$(comment "$TB" "$PA" "from B")")" ok "B comments on A's post (B is now a past commenter there)"
is S-4 "$(ok "$(comment "$TA" "$PB" "from A")")" ok "A comments on B's post (A is now a past commenter there)"
is S-5 "$(ok "$(comment "$TC" "$PB" "from C")")" ok "C comments on B's post too"
is S-6 "$(get "$TB" "posts?select=id&id=eq.$PA" | jq 'length')" 1 "control: B can read A's shared post"
is S-7 "$(ok "$(attach "$TA" "$A" "$B")")" ok "control: A can send B an attachment (B follows A)"
is S-8 "$(ok "$(reply "$TB" "$PB" "$A" "control reply")")" ok "control: B can privately reply to A on B's post"

# ---- the table cannot be written directly
is W-1 "$(ok "$(post "$TA" account_blocks "$(jq -nc --arg a "$A" --arg b "$B" '{blocker_user_id:$a,blocked_user_id:$b}')")")" refused "a member cannot insert a block row directly"
is W-2 "$(curl -s -o /dev/null -w '%{http_code}' "$API/rest/v1/account_blocks?select=*" -H "apikey: $AK")" 401 "signed out, the table is not readable"
is W-3 "$(ok "$(rpc "$TA" account_block_between "$(jq -nc --arg a "$A" --arg b "$B" '{a:$a,b:$b}')")")" refused "the helper is not callable by a member"
is W-4 "$(ok "$(rpc "$TA" block_account "$(jblock "$A")")")" refused "a member cannot block themself"
is W-5 "$(ok "$(curl -s -o /dev/null -w '%{http_code}' -X POST "$API/rest/v1/rpc/block_account" -H "apikey: $AK" -H 'Content-Type: application/json' -d "$(jblock "$B")")")" refused "signed out, block_account is refused"

# ---- A blocks B, from device one
is B-1 "$(block "$TA" "$B" "B51 b")" true "A blocks B: the server answers that the block is active"
is B-2 "$(follows "$B" "$A" approved)$(follows "$A" "$B" approved)" 00 "both follow rows went in the same call"
is B-3 "$(follows "$C" "$A" approved)$(follows "$A" "$C" approved)$(follows "$C" "$B" approved)" 111 "nobody else's follows were touched"
is B-4 "$(get "$TA2" "account_blocks?select=blocked_user_id,label&removed_at=is.null" | jq -r '.[0].blocked_user_id + "|" + .[0].label')" "$B|B51 b" "A's OTHER signed-in device reads the block"
is B-5 "$(get "$TB" "account_blocks?select=blocked_user_id" | jq 'length')" 0 "B cannot see that A blocked them"
is B-6 "$(get "$TC" "account_blocks?select=blocked_user_id" | jq 'length')" 0 "nor can a bystander"

# ---- existing access is gone
is X-1 "$(get "$TB" "posts?select=id&id=eq.$PA" | jq 'length')" 0 "B can no longer read A's shared post"
is X-2 "$(get "$TA" "posts?select=id&id=eq.$PB" | jq 'length')" 0 "nor A read B's"
is X-3 "$(ok "$(comment "$TB" "$PA" "again")")" refused "B can no longer comment on A's post"

# ---- new requests, both directions
is R-1 "$(ok "$(request "$TB" "$B" "$A")")" refused "B's new follow request to A is refused"
is R-2 "$(ok "$(request "$TA" "$A" "$B")")" refused "A's request to B is refused too (unblock first)"
is R-3 "$(isopen "$TB" "$A")" false "to B, A simply looks closed to requests"
is R-4 "$(isopen "$TC" "$A")" true "to anyone else A is still open"
is R-5 "$(follows "$B" "$A" requested)$(follows "$A" "$B" requested)" 00 "no request row exists either way"
is R-6 "$(ok "$(follow "$TB" "$B" "$A" approved)")" refused "B cannot insert an approved follow either"

# ---- private replies
n0=$(comments "$PB" "$B" "$A")
c=$(reply "$TB" "$PB" "$A" "after block")
is P-1 "$(ok "$c")" refused "B (blocked) cannot privately reply to A, a past commenter on B's post"
has_text P-2 "$(cat "$RESP")" "invalid recipient" "and the refusal is the ordinary 'invalid recipient'"
is P-3 "$(comments "$PB" "$B" "$A")" "$n0" "no reply row was written"
c0=$(comments "$PB" "$B" "$C")
is P-4 "$(ok "$(respond "$TB" "$PB" "to everyone")")" ok "B's reply to all commenters succeeds"
is P-5 "$(comments "$PB" "$B" "$A")" "$n0" "but A received nothing"
is P-6 "$(comments "$PB" "$B" "$C")" "$((c0+1))" "and C, not blocked, received it"
a0=$(comments "$PA" "$A" "$B")
is P-7 "$(ok "$(reply "$TA" "$PA" "$B" "blocker to blocked")")" refused "A cannot reply to B either while the block stands"
is P-8 "$(ok "$(respond "$TA" "$PA" "to everyone")")$(comments "$PA" "$A" "$B")" "ok$a0" "and A's reply-to-all leaves B out"

# ---- attachments
is T-1 "$(ok "$(attach "$TA" "$A" "$B")")" refused "A can no longer send B an attachment"
is T-2 "$(ok "$(attach "$TB" "$B" "$A")")" refused "nor B send A one"
is T-3 "$(ok "$(attach "$TA" "$A" "$C")")" ok "control: A can still send to C, who follows A"
is T-4 "$(get "$TB" "connected_attachments?select=id&sender_user_id=eq.$A" | jq 'length')" 1 "LIMIT, as designed: what B received before the block is still B's"

# ---- failure and retry: a repeat is safe, and heals a follow that reappeared
sq "insert into public.follows (follower_user_id, followed_user_id, status) values ('$B','$A','approved');"
is F-1 "$(block "$TA2" "$B")" true "the retry (from the other device) answers active again"
is F-2 "$(follows "$B" "$A" approved)" 0 "and removes a follow row that had come back"
is F-3 "$(psq "select count(*)||':'||coalesce(max(label),'') from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$B';")" "1:B51 b" "still one row, and a retry without a name keeps the name"
c=$(curl -s -o "$RESP" -w '%{http_code}' -X POST "$API/rest/v1/rpc/block_account" -H "apikey: $AK" -H "Authorization: Bearer not-a-token" -H 'Content-Type: application/json' -d "$(jblock "$C")")
is F-4 "$(ok "$c")$(psq "select count(*) from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$C';")$(follows "$C" "$A" approved)" "refused01" "a block call that fails writes nothing and removes nothing"

# ---- unblock, from device two
is U-1 "$(unblock "$TA2" "$B")" true "A unblocks B on the other device"
is U-2 "$(get "$TA" "account_blocks?select=blocked_user_id&removed_at=is.null" | jq 'length')" 0 "device one no longer lists B as blocked"
is U-3 "$(follows "$B" "$A" approved)$(follows "$A" "$B" approved)" 00 "unblocking restores no follow"
is U-4 "$(isopen "$TB" "$A")" true "B may ask again"
is U-5 "$(ok "$(request "$TB" "$B" "$A")")" ok "and B's new request is accepted as a request"
is U-6 "$(ok "$(reply "$TB" "$PB" "$A" "after unblock")")" ok "private replies work again"

# ---- legacy import respects what the server already holds
is L-1 "$(block "$TA" "$B" "old list" true)" false "an old device's list does NOT re-block B after the unblock"
is L-2 "$(psq "select removed_at is not null from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$B';")$(follows "$B" "$A" requested)" t1 "the row stays removed and B's request is untouched"
is L-3 "$(block "$TA" "$C" "old list" true)" true "a legacy block the server knows nothing about IS imported"
is L-4 "$(follows "$C" "$A" approved)$(follows "$A" "$C" approved)" 00 "and it removes the follows like any block"
is L-5 "$(block "$TA" "$C" "" true)" true "importing it again changes nothing"
is L-6 "$(unblock "$TA" "$G")" true "unblocking someone never uploaded records the decision"
is L-7 "$(block "$TA" "$G" "" true)" false "so a later legacy import of them is refused"
# ---- a block decided earlier and sent late carries its time (Codex, c619af4)
jearlier() { jq -nc --arg u "$1" --arg t "$2" '{p_user_id:$u,p_legacy:true,p_decided_at:$t}'; }
past=$(date -u -v-1H +%Y-%m-%dT%H:%M:%SZ); future=$(date -u -v+1H +%Y-%m-%dT%H:%M:%SZ)
is E-1 "$(rpcv "$TA" block_account "$(jearlier "$G" "$past")")" false "a block made BEFORE the unblock, sent after it, does not block again"
is E-2 "$(psq "select removed_at is not null from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$G';")" t "the unblock stands"
is E-3 "$(rpcv "$TA" block_account "$(jearlier "$G" "$future")")" true "a block made AFTER the unblock, sent late, does"
is E-4 "$(rpcv "$TA" block_account "$(jearlier "$G" "$past")")" true "an earlier block meeting an active one changes nothing"
is E-5 "$(unblock "$TA" "$G")" true "unblocked again"

# ---- an instruction is carried out only as the account it belongs to
is P-1 "$(ok "$(rpc "$TA" unblock_account "$(jq -nc --arg u "$C" --arg a "$B" '{p_user_id:$u,p_as:$a}')")")" refused "an unblock queued by another account is refused"
is P-2 "$(psq "select removed_at is null from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$C';")" t "and A's block on C is untouched"
is P-3 "$(ok "$(rpc "$TA" block_account "$(jq -nc --arg u "$G" --arg a "$B" '{p_user_id:$u,p_as:$a}')")")$(psq "select removed_at is not null from public.account_blocks where blocker_user_id='$A' and blocked_user_id='$G';")" refusedt "a block queued by another account is refused and writes nothing"
is P-4 "$(rpcv "$TA" unblock_account "$(jq -nc --arg u "$G" --arg a "$A" '{p_user_id:$u,p_as:$a}')")" true "naming one's own account is accepted"

is L-8 "$(block "$TA" "$B" "B51 b")" true "a deliberate block after an unblock DOES block again"
is L-9 "$(follows "$B" "$A" requested)" 0 "and removes the pending request"
is L-10 "$(rpcv "$TA" block_account "$(jblock "$(uuidgen | tr 'A-F' 'a-f')" "" true)")" false "an account that does not exist is not blocked and does not error"

# ---- a lapsed member
is M-1 "$(block "$TL" "$B")" true "a lapsed member can still block (not membership-gated)"
is M-2 "$(get "$TL" "account_blocks?select=blocked_user_id&removed_at=is.null" | jq 'length')" 1 "and read their own list"
is M-3 "$(unblock "$TL" "$B")" true "and unblock"

# ---- account deletion
sq "insert into public.account_blocks (blocker_user_id, blocked_user_id) values ('$G','$A') on conflict do nothing;"
before=$(psq "select count(*) from public.account_blocks where blocker_user_id='$G' or blocked_user_id='$G';")
curl -s -o /dev/null -X DELETE "$API/auth/v1/admin/users/$G" -H "apikey: $SR" -H "Authorization: Bearer $SR"
is D-1 "$before:$(psq "select count(*) from public.account_blocks where blocker_user_id='$G' or blocked_user_id='$G';")" "2:0" "deleting an account removes its rows as blocker and as blocked"

rm -f "$RESP"
echo
echo "B-51 rehearsal: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
