# External TestFlight beta — prepared 2026-12-13, not submitted

Nothing here has been entered in App Store Connect or sent to anyone.
Submitting for Beta App Review and adding the outside group are Samuel's
steps, after he approves this page.

## Why a new build

Build 2137 is the build Samuel device-tested. Xcode's upload log for it
(`MOTIVO_2026-12-13_14-43-15…xcdistributionlogs`) records
`testFlightInternalTestingOnly: true`, as do the three other uploads that
day (2127, 2134, 2135). A build uploaded that way can never be offered to
outside testers, so a new upload is needed.

The new build is the same app code. `git diff 9012c01..HEAD -- MOTIVO
MOTIVO.xcodeproj` is empty: every commit since 2137 is a record, a backend
script, a test or a draft. The only differences in the app are the build
number (the commit count) and the commit hash at the foot of Profile.

**Candidate: Études 1.0, build 2148 (`642335c`)**, archive `Etudes 13-12-2026, 18.29.xcarchive` in
Xcode's Organizer. iPhone and iPad, minimum iOS 26.4. Compared with 2137's
archive: the same files, entitlements and privacy manifest; `Info.plist`
differs only in the build number and commit. Unit suite on this code:
1,499 run, 6 skipped, none failed.

**Uploaded 2026-12-13** by Samuel from the Organizer, as an ordinary App
Store Connect build (Xcode's log: `testFlightInternalTestingOnly: false`).
Samuel added it to the outside group the same day; it is live with
external testers.

## What to Test (tester notes)

> **The home page is now a notebook.** Timing is one tool among the others. Tap Timer if you want to time a session, or leave it and just record, photograph, film, sketch on manuscript, keep a list or open a score.
>
> **Save…** Anything you capture without the timer can be kept with Save…. Choose Thought, or choose Session and add how long you worked. It starts private; turn on Share with followers if you want it shared.
>
> **Tool labels.** Each tool has its name underneath. You can hide the names in Profile → Settings → Show Tool Labels.
>
> **Timer.** The time and Pause, Finish and Reset sit together in one panel. The Timer tool is green while running and pale green when paused.
>
> **Blocking (Connected).** A block now applies to your account on all your devices. The person can’t ask to follow you again or reply to you privately. It doesn’t hide you from member search, and it doesn’t remove what they already received.
>
> **Also new:** deleting a journal entry asks first; Cancel in the editor asks before discarding changes; a thread you choose shows a tick.
>
> **Please try:** the new home page on iPhone and iPad; saving something as a Session with Save…; the timer on iPad in landscape with a list open; blocking and unblocking someone with two devices on one account.
>
> **Known:** Connected needs an Apple Account whose age Apple has confirmed as 18 or over (Settings → your name → Personal Information → Age Confirmation). Some confirmed adults may still be refused because Apple returns an earlier self-declared answer. We have reported this to Apple. Your journal is not affected. The pictures in About Études still show the previous home page.

## Beta App Review notes

Sign-in required: **No.** The journal works with no account.

> Études is a private practice journal for musicians. Everything except Connected works with no account and no sign-in: time or log a session, add notes, recordings, photos, manuscript sketches, scores and lists.
>
> Études Connected is an optional auto-renewing subscription for adults, for sharing sessions with followers the member approves. Shared journal content is visible only to approved followers. Members can find each other by name, which is how a follow is requested, so a member’s name and profile details are visible to other members.
>
> **Age, and what a reviewer may see.** Connected opens only when Apple’s Declared Age Range returns a confirmed adult for the Apple Account on the device (iOS 26.5 or later; Settings → [name] → Personal Information → Age Confirmation). Études does not receive a date of birth or verification method. For Connected members, it stores only that Apple has confirmed eligibility as an adult.
>
> In a TestFlight build the app receives Apple’s real answer for that Apple Account. The Sandbox Apple Account’s Age Assurance setting (Settings → Developer) is read only by a development-signed build, so it cannot be used to pass the check in this build. If Apple does not return a confirmed adult, the app says so and Connected stays closed; nothing else is affected. This build contains no demo mode and no way around the check.
>
> Some confirmed adults may still be refused because Apple returns an earlier self-declared answer (Feedback FB25211228, open). We have asked App Review how access should be arranged if the review device is not admitted (case 103042082241) and will follow that guidance.
>
> To reach Connected on an admitted device: Profile (top left) → Explore Connected → Continue → Sign in with Apple → Subscribe (Sandbox).
>
> **Safety (Guideline 1.2).** Shared text is filtered for objectionable words. Report and Block are on every member’s profile (the "…" button) and on comments. A block applies to the member’s account on all their devices; blocked accounts are listed in People → Blocked. Reports go to support@etudes.app.
>
> **Account deletion:** Profile → Delete Account, available without an active subscription.
>
> **iCloud sync** (Profile) is optional and off by default. It keeps the person’s private journal the same on their own devices through their own iCloud, and is separate from Connected.

## Limitations to accept before submitting

- **A reviewer may not reach Connected** (above). Apple has not yet replied
  to case 103042082241.
- **C-113:** some confirmed adults may still be refused because Apple
  returns an earlier self-declared answer. Fails safe.
- **Privacy policy.** Blocks are now stored on the server (B-51), and the
  policy wording for that (P7, T6 in
  `docs/sync-trial/policy-drafts-icloud-sync.md`) is not published.
- **About Études** still shows the previous home page in one picture.
- **Not seen on a device:** the paywall's standard-price wording; leaving
  the paywall during sign-in and the sign-in failure message (unit tests
  only); the two alerts a blocked member sees (below).

## Blocking: what a blocked member's app does (checked 2026-12-13)

- **Production, disposable members** (`supabase/tests/b51/
  verify-production.sh`, 42 pass): a follow request across a block answers
  HTTP 403; a private reply answers HTTP 400 "invalid recipient".
- **The app's own code against the local backend**
  (`AccountBlocksLocalStackTests.testARefusedFollowAndReplyAcrossABlock
  AreHandledCleanly`), with both working before the block:
  - Follow: the request is marked "Requested", then taken back, and the
    app sets the message "This user isn’t accepting follow requests right
    now." (the alert that shows it has not been seen on a screen). No request row
    exists. The block is not revealed.
  - Private reply: the test shows the call failing and nothing written
    on the server. From reading the code, not from the test or a screen:
    Comments shows "Couldn’t Post — Please try again.", keeps the draft,
    and has no spinner on this path.
  - Reply to all commenters: succeeds and leaves out the member who
    blocked.
- **Not seen on a screen.** The simulator cannot sign in to Connected, and
  no device holds a disposable account that is both subscribed and blocked.
- **Two things to know, neither changed:** "Please try again" on a reply
  that will never go through is vague, which also keeps the block from
  being revealed. And, from reading the code, the "reply to N commenters"
  count on a blocked member's device still counts the person who blocked
  them, though that person receives nothing.
