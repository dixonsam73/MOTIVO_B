# App Review access through the adult gate (nothing sent)

Prepared 2026-12-13. The enquiry below is ready for Samuel to read and
send himself; nothing here has been sent or entered. It does not wait for
the blocking work, the device checks or a recording. No reviewer exception, bypass or demo mode exists or is being
built. The Feedback follow-up on the underlying bug (FB25211228) stays
separate from this.

## Why the ordinary route may not be enough

- Connected opens only when Apple's Declared Age Range returns an adult
  range with the declaration `confirmed` (iOS 26.5 or later). Self-declared
  or guardian-declared is refused, and so is a declined or failed request.
- `confirmed` is Apple's own statement that it has confirmed the person's
  age. Études never learns how. Whether a review device's Apple Account
  is in that state is not something we can know or arrange.
- C-113: on Device A, Apple went on returning the earlier self-declared
  answer after the account was confirmed, on four attempts between
  2026-10-16 and 2026-12-06. A reviewer who confirms during review could
  meet the same.
- The gate is on the device as well as the server, so an arrangement on
  the server alone would not let a reviewer in.

## Enquiry to App Review (ready to send)

Send through App Store Connect → Contact Us → App Review → "Request
guidance before submitting" (or the nearest topic offered), from the
Account Holder's account.

> Subject: Études (not yet submitted) — reviewer access where a feature needs a confirmed adult from Declared Age Range
>
> Hello,
>
> We are preparing the first submission of Études (bundle com.sdsongs.etudes), a practice journal for musicians. The journal needs no account and is fully usable by a reviewer.
>
> One optional feature, Études Connected (an auto-renewing subscription for sharing sessions with approved followers), is for adults only. We gate it with the Declared Age Range framework: Connected opens only when `requestAgeRange` returns an 18+ range whose `ageRangeDeclaration` is `.confirmed`. We do not accept a self-declared answer, and the app does not ask for or receive a date of birth.
>
> Two things may stop your reviewer reaching Connected:
>
> 1. The Apple Account on the review device may not return `.confirmed`.
> 2. On one of our own test devices, the framework kept returning the earlier self-declared answer after the account's age had been confirmed in Settings. That is filed as FB25211228, with a sysdiagnose.
>
> If your reviewer cannot pass the ordinary gate, what arrangement does App Review require so that Connected can be reviewed? In particular: will the review device's account return `.confirmed`? If it will not, please tell us what you would accept, before we build or change anything. We have not built a demo mode or any way round the age check, and would not add one without your agreement.
>
> We can supply full review notes with the submission, and a screen recording if that would help.
>
> Thank you,
> Samuel Dixon, SD Songs Limited

## Supporting material (not needed to send the enquiry)

The enquiry can go now. A recording may support review later; it does not
replace reviewer access unless Apple says so.

- **A screen recording of the Connected flow.** It needs a device that is
  both isolated and admitted by the gate, with disposable accounts and
  demonstration content only. **No device meets both today:**
  - Device B and the iPad pass the gate but hold Samuel's real journal and
    account. They are for looking only: no account switching and no
    Delete Account there, and nothing is recorded from them.
  - Device A is the disposable device, but Apple still returns its stale
    answer there (C-113), so the gate refuses it. Before Device A is used
    for anything destructive, check that it is isolated: Settings → the
    Apple Account at the top is not Samuel's main one or, if it is, in
    Études → Profile iCloud sync is off and no entry of his is in the
    journal. If either is in doubt, treat it as not isolated.
  - So the full recording waits for C-113 to clear on Device A, or for
    another spare device whose Apple Account returns a confirmed adult.
  The flow to record then, with two disposable Sandbox accounts: Profile
  → Explore Connected → the age request → Sign in with Apple → the
  paywall with price, renewal and cancellation lines → subscribe in
  Sandbox → find the other test member → follow request and approval →
  share a session → comment and reply → Report and Block → People →
  Blocked → Leave Connected → Delete Account (the disposable account).
- **Available now, on Device A after the isolation check:** a recording
  or still of the refusal a reviewer would meet ("Études Connected is for
  adults whose age Apple has confirmed…"), so they recognise it as the
  gate and not a fault. Nothing destructive is involved.
- The Feedback number, FB25211228, for reference only. That case is
  followed up separately with Developer Support and is not part of this
  enquiry's ask.

## Review notes (draft, for the submission; adjust to Apple's reply)

> Études is a private practice journal. Everything except Connected works with no account and no sign-in: record a session, add notes, recordings, photos, scores and lists.
>
> Études Connected is an optional auto-renewing subscription for adults, for sharing sessions with followers you approve. Shared journal content is visible only to followers the member has approved; a follow must be requested and accepted. Members can find each other by name in Connected, which is how a follow is requested, so a member’s name and profile details are visible to other members.
>
> Age. Connected requires iOS 26.5 or later and an Apple Account for which Apple's Declared Age Range returns a confirmed adult (Settings → [your name] → Personal Information → Age Confirmation). Études does not receive a date of birth or verification method. For Connected members, it stores only that Apple has confirmed eligibility as an adult. If Apple does not return a confirmed adult, the app says so and Connected stays closed; the journal is unaffected. [Add here whatever access arrangement Apple specifies.]
>
> To reach Connected: Profile (top left) → Explore Connected → Continue → Sign in with Apple → Subscribe (Sandbox).
>
> Safety (Guideline 1.2). Shared text is filtered for objectionable words. Report and Block are on every member’s profile (the "…" button) and on comments. Blocked accounts are listed in People → Blocked. Reports go to support@etudes.app and are acted on promptly.
>
> Account deletion: Profile → Delete Account, available without an active subscription.
>
> iCloud sync (Profile) is optional and off by default. It keeps the person's private journal the same on their own devices through their own iCloud, and is separate from Connected.

## If Apple says a different arrangement is needed

Bring the reply back before anything is built. What Apple would have to
confirm first, since its guidance allows a built-in demo mode only in
certain circumstances and with prior approval: that a demo of Connected is
acceptable for this app; whether it must use live services or may show
fixed sample content; and that it may sit behind something only the
reviewer has. Any such build needs Samuel's approval as well.
