# App Review access through the adult gate — drafts (nothing sent)

Prepared 2026-12-13. Samuel sends the enquiry; nothing here has been sent or
entered. No reviewer exception, bypass or demo mode exists or is being
built. The Feedback follow-up on the underlying bug (FB25211228) stays
separate from this.

## Why the ordinary route may not be enough

- Connected opens only when Apple's Declared Age Range returns an adult
  range with the declaration `confirmed` (iOS 26.5 or later). Self-declared
  or guardian-declared is refused, and so is a declined or failed request.
- Apple documents `confirmed` as a person having confirmed their age by
  selfie, credit card or government ID. Whether a review device's Apple
  Account is in that state is not something we can know or arrange.
- C-113: on Device A, Apple went on returning the earlier self-declared
  answer after the account was confirmed, on four attempts between
  2026-10-16 and 2026-12-06. A reviewer who confirms during review could
  meet the same.
- The gate is on the device as well as the server, so an arrangement on
  the server alone would not let a reviewer in.

## Enquiry to App Review (draft)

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
> If your reviewer cannot pass the ordinary gate, what arrangement does App Review require so that Connected can be reviewed? For example: will the review account return `.confirmed`; would a screen recording of the complete Connected flow be accepted as supporting material; or do you require something in the build, in which case please tell us what you would accept before we build it. We have not built a demo mode or any way round the age check, and would not add one without your agreement.
>
> We can supply the recording and full review notes with the submission.
>
> Thank you,
> Samuel Dixon, SD Songs Limited

## Supporting material to have ready

- **A screen recording** made on Device B (Release), using a demonstration
  account and demonstration content only (no real member's posts or
  names): Profile → Explore Connected → the age request and Apple's sheet
  → Sign in with Apple → the paywall with price, renewal and cancellation
  lines → subscribe in Sandbox → find a member → follow request and
  approval → share a session → comment and reply → Report and Block on a
  profile and a comment → People → Blocked → Leave Connected → Delete
  Account. It supports the enquiry. It is not offered as a substitute for
  reviewer access unless Apple says it may be.
- A still of the refusal a reviewer would see ("Études Connected is for
  adults whose age Apple has confirmed…"), so they recognise it as the
  gate and not a fault.
- The Feedback number, FB25211228.

## Review notes (draft, for the submission; adjust to Apple's reply)

> Études is a private practice journal. Everything except Connected works with no account and no sign-in: record a session, add notes, recordings, photos, scores and lists.
>
> Études Connected is an optional auto-renewing subscription for adults, for sharing sessions with followers you approve. Strangers cannot see anything: a follow must be requested and approved.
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
