# Études — Working Context

iPhone app, with native iPad planned for launch: a local-first journal for
musicians, with an optional paid **Études Connected** social layer (Supabase +
StoreKit 2 + Sign in with Apple).
**Not yet publicly released.** Production holds only beta/test identities.

- Branch `feature/solo-connected`. "MOTIVO" is the legacy name of the project,
  scheme and source folder; the product is `Etudes.app`, displayed as "Études".
  Renaming is not release work.
- `CLAUDE.md` and `AGENTS.md` are the same file, for Claude and for Codex. Keep
  them identical.
- **The release task list is `RELEASE.md`.** It is the only task list.
- History up to 2026-09-22, including every phase record, is in
  `docs/history/CLAUDE-through-2026-09-22.md`. Read it only when you need the
  reasoning behind something. It is not current state.

---

## How we work

**Samuel owns product direction and makes the final call.** Agents recommend,
including recommending that something is not worth doing.

**Before scoping anything, answer three questions in one sentence each:**
1. Does Apple or Supabase already do this? (Founding 500 became Apple's
   introductory offer after a long custom design nobody needed.)
2. Would a real user notice if we didn't do it?
3. If it's wrong, can we fix it after launch?

If (3) is yes: build it simply, test it, ship it. No scope document.

**Proportionality.** Full rigour is only for these four: irreversible loss of a
real user's data; money, subscriptions or ownership; security; and App Review
blockers. Everything else: fix, add a test, write a one-line register entry.

**Warning signs, not rules.** A scope over one page, or a fix for a small bug
heading past ~200 lines, means stop and give Samuel a brief explanation first.

**Review (Codex).**
- Only for production database or Edge Function changes, money/ownership, and
  anything that deletes data.
- One round by default. Findings must name a concrete failure scenario, and
  Samuel decides what is fixed.
- A further round is only for a specific, demonstrated, serious unresolved
  defect, and must not widen the task.
- No reviews of design documents about hypothetical scenarios.

**Documentation.** Reasoning goes in commit messages. Findings go in
`docs/audit-findings.md` as short rows. Tasks go in `RELEASE.md`. No per-step
records, handovers, checkpoints or "fresh window" documents. Correct stale text
in place; don't add a "CORRECTED" paragraph on top of it.

---

## Architectural invariants

1. **The local journal is never deleted by any Connected or membership action.**
   `LocalFactoryReset.perform` has exactly two callers, both user-confirmed, in
   `ProfileView` (Solo erase, Connected delete). Don't add a third.
2. **If nobody else can see it, it does not belong on Supabase.** Only sessions
   the user explicitly shares are uploaded; Solo uploads nothing.
3. **Reversible decisions may rely on client evidence; irreversible ones need
   authoritative server evidence.**
4. **Personal durability follows Apple's normal backup model**, independent of
   Connected.
5. **Age.** Solo has no Études-imposed age restriction, and legal advice
   confirms Solo is outside the Online Safety Act. **Connected launches 18+
   only** (decided 2026-09-18), gated on Apple's Declared Age Range under a
   **risk-based approach** (decided 2026-10-15 after legal advice that Apple's
   signal isn't highly effective age assurance; see `RELEASE.md`), accepting
   **only Apple-`confirmed` adults** (decided 2026-10-15). Built 2026-10-15
   (`ConnectedAgeGate`): Connected mode needs Apple's `.confirmed` 18+ answer
   on the device, checked only for Connected identities, so Solo is never
   asked; the server accepts only `band_18_plus` and keeps an anonymous
   refusal count. B-40, the band columns and `tg_directory_requires_band`
   deliberately stay on the server. Age eligibility must never gate account
   deletion.

## Settled behaviour — don't change without Samuel

- Leaving Connected is not leaving Études. No subscription event (cancel, grace,
  retry, expiry, refund, revocation) touches local data.
- **Membership never gates account deletion.** A lapsed member must be able to
  delete their account without resubscribing.
- Deleting a Connected account deletes the member's own backend content: posts,
  comments they authored, attachments they sent. Content *addressed to* them by
  others survives (B-19).
- Expiry is not deletion. Expiry cleanup is a separate worker with its own
  retention rules and a 60-day quarantine. It needs a live Apple read before
  acting, and notifications only ever schedule it. The retention matrix is in
  the history file.
- "Share with followers" defaults ON, with a "Default to Private Posts"
  preference. Thoughts default to private but **can** be shared. Never describe
  them as "never shared".
- Unsharing deletes the backend post (demote first, then delete, through the
  durable queue).
- **Connected video goes as a prepared copy** (decided 2026-12-26, C-75;
  being built, progress in `RELEASE.md` section B). 1080p HEVC at about 5 Mbps, SDR, at
  most 30 fps, sound kept. 60 seconds encouraged, 75 seconds maximum,
  and 50 MiB checked on the finished file whatever the Supabase plan.
  Choosing to share is the consent. Never shortened, left out or
  degraded automatically, and the original is never the fallback.
  Outside Études shares stay full length. Nothing shared carries
  location, device or date, or picture or sound from outside what the
  file plays. Journal originals are never changed. No custom encoder or
  kept copy of the share file without Samuel.
- **One shared profile** (decided 2026-11-11, C-192). A change to the name,
  location, instruments or avatar that iCloud sync delivers, from a Solo
  device included, is published to the same owner's Connected profile by a
  device signed in to Connected. A Solo device publishes nothing and gains
  no credentials. A publication of the picture a device already holds is
  an echo and is not read back; a real avatar change from a Connected device
  whose sync is off is followed.
- Founding 500 = Apple's one-year introductory offer on both products, withdrawn
  manually around 500. There is no custom grant mechanism.
- **iPad and the manuscript sketch ship at launch** (decided 2026-11-20;
  plan in `RELEASE.md` section B). The existing appearance, navigation and
  behaviour are preserved; pages are adapted one at a time with Samuel's
  sign-off. One app window, one manuscript page. No sidebar, separate
  sketchbook, ink revision or history system, or prerequisite controller
  refactor. Additional manuscript pages remain after launch.
- **Score markup ships at launch** (Samuel, 2026-12-21, superseding the
  2026-11-20 deferral). The plan is in `RELEASE.md` section B.
  Keep the existing Scores reader and the Pencil interaction Samuel
  approved on iPad. Markup is explicit. Outside it, marks stay visible
  and normal navigation continues. Sketch and Markup share one adaptive
  drawing toolbar, including a yellow highlighter and an iPad finger
  drawing switch. Sketch keeps its paper, title and Save/Cancel behaviour.
  Score ink saves automatically, stays editable on the owner's devices
  through optional iCloud sync and never changes the source PDF. Only an
  explicit annotated share includes marks, flattened into a separate PDF.
  A score is a living document (Samuel, 2026-12-21). The owner's
  Journal shows the latest marks and erasures on the attached pages.
  **Edit in Scores** opens the corresponding original page. Done
  returns to the same excerpt. Removing a score from the library
  leaves saved references readable with their marks. No session
  copies of ink. In Études Dev, ink is local and the sample clears on
  close. In Études Dev and Études Sync Test, sharing from Scores
  defaults to **Original** for each page selection. **Annotated**
  makes one flat copy for Person, Ensemble or Outside Études.
  Journal and Feed shares never add the owner's marks. Études Sync Test
  can exchange individual page drawings and Journal links through
  the private development container. Check this on disposable scores
  only. Keep ink out of Release until the Production schema is verified.
- **Private iCloud sync is built; its implementation phase closed after
  build 1949** (2026-11-20). Completed reviews stay closed: no new audit or
  repeated full trial without a concrete new defect. It stays off by
  default. Since 2026-12-06 (build 2076) the outside TestFlight group has
  a build that can sync, by Samuel's decision. **It ships in the public
  release, off by default** (decided 2026-12-13), subject to the device
  acceptance checks in `RELEASE.md`. The app calls it "iCloud sync": the
  person's private journal between their own devices, separate from paid
  Connected, never described as a backup.

## Backend facts

- Membership is server-authoritative and **enforced** through RLS. Verified
  Sandbox membership counts as entitled (scope 011, deployed 2026-09-15), so
  TestFlight and App Review purchases work.
- The expiry cleanup worker is armed (daily 03:17 UTC). Its earliest possible
  real candidate is 2026-11-01. Kill switch: unset `CLEANUP_MODE`.
- Edge Functions: `appstore_notifications_v1`, `appstore_reconcile_v1`,
  `membership_attest_v1`, `membership_cleanup_v1`, `delete_account_v1`,
  `revoke_apple_identity_v1`. `verify_jwt` is pinned in `supabase/config.toml`.
- **Production SQL:** put the guard inside the transaction and end with a
  `SELECT` that returns a row. "Success, no rows" can mean the wrong text ran.
  `supabase db query` runs every statement and returns only the last result.
  **Its exit code is 0 even on failure**, so read the response body.
- `supabase db query --linked` bypasses RLS, so it can never prove a policy
  works. Use PostgREST with a real JWT.
- `supabase storage rm` silently does nothing (CLI 2.113.0). See
  `supabase/README.md` for the working route.
- The `supabase` CLI prints JSON only when it detects an agent; in Samuel's
  terminal it prints a table. A script he runs must pass
  `--output-format json`.
- Avatars (B-48, applied 2026-11-12): `account_directory.avatar_key` may only
  name an image in the row's own `users/<user_id>/` folder (a CHECK), either
  the old `avatar.jpg` or a per-upload `avatar-<32 hex>.jpg`. Per-upload
  images can be inserted and deleted by their owner, never updated. The
  rollback script restores policies only; the constraint stays.
- Blocking (B-51, applied 2026-12-13): a block belongs to the Connected
  account. `block_account` and `unblock_account` are the only writers of
  `account_blocks`, are **not** membership-gated, and a block removes both
  follows in the same transaction. New follow requests and private replies
  across a block are refused. The rollback script leaves that refusal off
  (degraded); `…-reenforce-production.sql` restores it.
- Every production schema change must also land in `supabase/migrations/`, or
  local rehearsals test the wrong thing.
- Secrets live in `~/.etudes-secrets/` and Supabase secrets, never in the repo.

## Build and test

```
xcodebuild -project MOTIVO.xcodeproj -scheme MOTIVO -configuration {Debug|Release} -destination 'generic/platform=iOS Simulator' build
xcodebuild test -project MOTIVO.xcodeproj -scheme MOTIVO -only-testing:MOTIVOTests -destination '<simulator>'
```

- Deployment target **iOS 26.4**, for the whole app. Every configuration
  runs natively on iPad with one app window (`RELEASE.md` section B):
  Debug since 2026-11-20, Sync Test and Release since 2026-11-22.
  `SchemeConfigurationGuardTests` pins this. Native iPad Release builds
  have been on TestFlight since build 2034 (2026-11-22).
- **Only Release can make purchases.** Debug's bundle id
  (`com.samueldixon.motivo.dev`) is unknown to App Store Connect, so products
  come back empty. The shared scheme's Run action **must stay Release with no
  StoreKit configuration**. `SchemeConfigurationGuardTests` enforces this; it
  has been silently reverted twice.
- `Etudes.storekit` is opt-in only (Run → Options), and never ships.
- Always check Release as well as Debug; there are many `#if DEBUG` blocks.
- The build number is the git commit count, and the foot of the Profile page
  shows it with the short commit hash (`-dirty` if app source was uncommitted). Set by the "Stamp
  Build Number" script phase.
- Release-readable logging: `os.Logger` with `privacy: .public`. Xcode's console
  shows it live.
- **Private iCloud sync** (`MOTIVO/SyncTest/`) compiles into every build and
  is **off by default**: the state file is the switch, written only by the
  person's tap. Which builds CAN sync is the build setting
  `ETUDES_CLOUDKIT_CONTAINER` (`JournalSyncCapability`): `SyncTest` (bundle
  `com.samueldixon.motivo.synctest`, the development container) and, since
  2026-11-10, **Release** (`iCloud.com.sdsongs.etudes`, its own
  `MOTIVO-Release.entitlements`). **Debug never syncs** and carries no
  iCloud or push. With sync off no build makes an engine or touches
  CloudKit or push; the one thing that runs is the edit clock
  (`userModifiedAt` on a saved entry or attachment, C-197), so an edit made
  before sync is turned on is not lost to an older cloud copy.
  `SyncOffByDefaultTests` guards all of this. A new
  synced field must be added to the Production schema first
  (`docs/sync-trial/check_schema.py`). On TestFlight as an internal build
  since 2026-11-10, and with the outside test group since 2026-12-06
  (build 2076).

## Devices and Sandbox

| Label | Device | Installed |
|---|---|---|
| Device A | iPhone 16e ("SD beta burner") | Release only |
| Device B | iPhone 17 Pro ("SD iPhone") | Release (TestFlight), "Études Sync Test" **and** "Études Dev" (Debug, no sync) |
| iPad | iPad Pro 11" M4 | Release (TestFlight), "Études Sync Test" **and** "Études Dev" (Debug, no sync) |

- Any device QA step must name the device **and** the install.
- **Device B and iPad have Études Sync Test 2252 (`a49cd33`)**.
  Samuel confirmed that score markup sync and Journal editing passed on both.
  Device B uses Trial Owner A. The iPad used that view for one launch.
  Keep both saved owners and journals intact.
- **Device B has Études Dev 2267 (`af30ae2-dirty`: `af30ae2` plus
  step 7, lossless recordings, and C-326 as committed next, without
  C-326's last adjustment, the refusal to fall back to a file's own
  name)**, installed 2027-01-01 for the Connected video checks in
  `RELEASE.md` section B. **iPad has Études Dev 2263 (`817fb57-dirty`: C-327 and
  step 4, without the C-328 fix)**. Both cover the annotated
  PDF sharing checks in section B, step 6b.
  The approved Apple Music Precision player stays iPhone-only in Études Dev.
  Samuel approved the 2249 Journal and Scores workflow on both devices
  (2026-12-22), including Apple Pencil on iPad. Check the commit as well
  as the number and coordinate before replacing either Dev install.
  Neither install is TestFlight evidence.
- **Device B also has Video Spike** (`com.samueldixon.motivo.videospike`),
  a separate test app for the Connected video measurements. It holds
  copies of Samuel's test recordings, which carry his location. It reads
  no Études data. Remove it only with his agreement.
- **Never use Samuel's own Études Dev account/history for destructive tests.
  Never run Erase All on Device B.**
- **Since 2026-12-06 Samuel's own journal also lives in Études (TestFlight)
  on Device B**, syncing through his iCloud with the iPad's Études
  (TestFlight). Neither install is for destructive tests any more, and
  nothing is deleted from that iCloud journal without his word.
- A clean first purchase needs a **fresh Sandbox tester**. Clearing purchase
  history has never worked here.
- Xcode's sandbox renews on an accelerated clock (monthly ≈ minutes). TestFlight
  renews daily, up to ~6 times.
- A final TestFlight checkpoint is still required before release.

## Where things are

- `RELEASE.md` — what's left before launch.
- `docs/audit-findings.md` — finding register (C-n client, B-n backend).
- `docs/qa-plan.md` — manual QA reference.
- `docs/architecture.md` — data domains.
- `docs/app-store-privacy-disclosures.md` — privacy-label mapping.
- `supabase/README.md` — backend operations.
- `docs/history/` — everything historical.
