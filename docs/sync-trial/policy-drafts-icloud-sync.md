# Privacy policy and terms — drafts for optional iCloud sync (superseded)

**Superseded 2026-12-13.** The approved, complete text is in
`docs/legal/privacy-policy.md` and `docs/legal/terms-of-use.md` (built by
`docs/legal/build_legal.py`, which also makes the website pages). It
includes these items with Samuel's corrections of that day: "Solo" removed,
the "Your private journal" paragraph, and the refined blocking wording.
What follows is the working draft, kept for the reasoning only.

Written 2026-11-04 for Samuel's review. **iCloud sync ships at public
launch, off by default (decided 2026-12-13), so this text is now needed
before release.** The documents of record are the
Desktop drafts (`~/Desktop/ETUDES legal documents/Etudes-Privacy-Policy-DRAFT-2026-09-23.docx`
and `Etudes-Terms-of-Use-DRAFT-2026-09-23.docx`, both "Last updated: [date of
publication]"); the website copies at `etudes.app/privacy` and `/terms` are
holding pages. Each item below quotes the current passage and gives the
replacement beside it. Nothing has been changed in the drafts or published:
applying and publishing them is Samuel's step.

Revised 2026-12-13 on Samuel's instruction, three ways. The replacements
say "your device" where the statement is as true of an iPad (the "Current"
quotes are left as the Desktop drafts have them). They separate the private
iCloud journal from the profile a Connected member publishes. And they no
longer say that synced profile details never reach us: under the settled
"one shared profile" behaviour (C-192), a device signed in to Connected
publishes a profile change that iCloud sync delivered to it. The journal is
never published that way. iCloud sync still ships at launch, off by default,
separately from Connected membership; none of this changes behaviour.

Other "iPhone" wording to correct in the Desktop privacy draft while
applying this (P6 below lists it).

What the sync does, as built (the wording must stay true to this):

- Off by default. The person turns it on in Profile ("Sync this journal with
  iCloud") or on the set-up screen of a second device.
- On, it uploads to **the person's own iCloud private database** (Apple's
  CloudKit, container `iCloud.com.sdsongs.etudes`): the journal (sessions,
  Thoughts, notes, titles, tags, favourites, privacy choices and page
  selections), attachments (photos, videos, recordings, PDFs), scores and
  their reading positions, the profile name, location and avatar, the
  personal settings (Journal Tint, instrument colours, primary activity),
  saved Lists and the Lists settings per activity and instrument. We cannot
  read any of it; Apple holds it under Apple's terms, counted against the
  person's iCloud storage.
- Not synced: ensembles and everything else that belongs to Études
  Connected; tool visibility and layout settings; drafts, the running timer
  and unfinished recordings.
- Sync is not a backup: it keeps devices the same, so a deletion on one is a
  deletion everywhere; Apple's normal device backup remains the backup.
- Turning it off keeps everything on the device and stops sending and
  receiving; what was uploaded stays in iCloud until it is removed (from
  another device with sync on, or through iCloud's own data management).
- "Remove Études Data from This Device" leaves the iCloud journal and other
  devices unchanged; the journal can be restored to that device afterwards.
- Deleting a Connected account erases this device's Études data and deletes
  the Connected content; it does **not** touch the iCloud journal, which
  stays for the person's other devices or a later restore — also when sync
  was turned on once and is off now (the upload is kept, as section 3 says).

## Privacy policy

**P1 — Section 1, opening paragraph.**

Current:

> Études on its own (Solo) collects nothing. Your journal, recordings, scores, lists and settings stay on your iPhone. You need no account, and nothing is sent to us.

Replacement:

> Études on its own (Solo) collects nothing. Your journal, recordings, scores, lists and settings stay on your device, and nothing is sent to us. You need no account. If you choose to turn on iCloud sync, Études keeps a copy of your journal in your own iCloud account so that your other devices show the same journal; we cannot see it (section 3).

**P2 — "If you're young" paragraph.**

Current:

> … Everything you write, record or save in it stays on your iPhone. We don't collect anything from Solo, we can't see it, and nobody else can either. …

Replacement:

> … Everything you write, record or save in it stays on your device, or, if you turn on iCloud sync, in your own iCloud account. We don't collect anything from Solo, we can't see it, and nobody else can either. …

**P3 — Section 3, "What stays on your iPhone" (title and body).**

Current:

> 3. What stays on your iPhone
> Your journal, sessions, notes, Thoughts, recordings, photos, videos, scores, lists, tasks and settings are stored on your device. They are included in your normal iPhone backups (iCloud or your computer), which Apple provides under its own terms. We cannot see any of it. Your membership ending, for any reason, never deletes any of it.

Replacement:

> 3. What stays on your device, and optional iCloud sync
> Your journal, sessions, notes, Thoughts, recordings, photos, videos, scores, lists, tasks and settings are stored on your device. They are included in your normal device backups (iCloud or your computer), which Apple provides under its own terms. We cannot see any of it. Your membership ending, for any reason, never deletes any of it.
>
> iCloud sync is optional and off until you turn it on in Profile. When it is on, Études uploads your journal and its attachments, your scores, your profile name, location and photo, and your Études settings and lists to the private part of your own iCloud account, and brings them to your other devices signed in to the same iCloud account. This uses Apple's iCloud under Apple's terms and counts against your iCloud storage. We cannot read what is in your iCloud account, and your journal is not sent to us by iCloud sync. iCloud sync is not Études Connected and needs no membership: Connected is the paid sharing service described in section 4, and ensembles and the other Connected features are not part of this sync.
>
> Your profile is the one exception to keep in mind. You have a single profile. If you are a Connected member, your name, place, instruments and photo are also published to your Connected profile (section 4), which we hold and other members can see. So if you change one of them on a device that is not signed in to Connected, iCloud sync carries the change to your other devices, and a device that is signed in to Connected then publishes it to your Connected profile. If you are not a Connected member, your profile goes no further than your own iCloud account.
>
> Sync keeps your devices the same; it is not a backup. If you delete something on one device it is deleted on the others. Keep your normal device backup.
>
> Turning sync off keeps everything on that device and stops it sending and receiving. What was already uploaded stays in your iCloud account until it is removed: delete it from another device that still syncs, or remove the Études data from iCloud in your device's Settings (Apple Account → iCloud → Manage Storage).
>
> "Remove Études Data from This Device" (Profile) removes the journal from that device only; your iCloud copy and your other devices are unchanged, and you can restore the journal to that device later.

**P4 — Section 7 (deletion), the "Delete Account" paragraph.**

Current:

> Profile → Delete Account removes your Connected account and your posts, comments you wrote and files you sent, even if a follower still has them in their inbox. It does not delete comments other people wrote to you, or anything someone has already saved to their own device. It never requires an active membership. It also erases all Études data on that iPhone, including your journal, as the button says, so keep a copy of anything you want first. The only exception is data we must keep by law (see section 8).

Replacement:

> Profile → Delete Account removes your Connected account and your posts, comments you wrote and files you sent, even if a follower still has them in their inbox. It does not delete comments other people wrote to you, or anything someone has already saved to their own device. It never requires an active membership. It also erases all Études data on that device, including your journal, as the button says, so keep a copy of anything you want first. If you have previously turned on iCloud sync, whether or not it is on now, the copy of your journal in your own iCloud account is not deleted by this: it stays for your other devices, or for restoring later, until you remove it yourself (section 3). The only exception to deletion is data we must keep by law (see section 8).

**P5 — Section 2 / the data table, if the policy lists where data is stored
(Samuel to check the Desktop draft's table).** Add one row: *iCloud sync
(optional)* — the journal, attachments, scores, profile name, location and
photo, settings and lists — stored in your own iCloud account by Apple;
the journal, scores, settings and lists are not received by us; the profile
details are received by us only if you are a Connected member, as your
Connected profile (see "Your profile"); kept in iCloud until you remove it
or turn sync off and delete it from iCloud.

**P6 — other wording in the Desktop privacy draft to correct (found
2026-12-13 by reading it; not changed).**

- Opening: "Études is an iPhone app made by SD Songs Limited" → "Études is
  an iPhone and iPad app made by SD Songs Limited".
- "Your profile": after "…unless you turn off Let other members find you in
  Profile." add: "If you use iCloud sync, a change you make to these on any
  of your devices reaches your Connected profile (section 3)."
- Shared sessions: "(the score itself stays on your phone)" → "(the score
  itself stays on your device)".
- "Age": "and your iPhone remembers the answer" → "and your device
  remembers the answer". The rest of that paragraph already matches what is
  stored: only that Apple confirmed 18 or over, no date of birth and no
  method.
- Reports: "If you contact us or report something, your email and what you
  tell us…" already covers the emailed reports now declared as Customer
  Support. No change.
- Blocking: see P7.

**P7 — Blocking follows the Connected account (B-51, applied to production
2026-12-13). Not published; needs Samuel's approval.** Three places in the
privacy draft, and one in the terms (T6).

(a) Section 4, the list of what Connected holds: a new item after
"Connections".

Current: no item. (The list ends with a sentence that says the opposite;
see (b).)

Proposed:

> **Accounts you block**
> Which accounts you have blocked, and the name each had when you blocked it. We keep this so that a block applies to your Connected account on all your devices. The other person isn't told and can't see it. Blocking removes the follow in both directions, so neither of you sees what the other shares from then on, and it stops them asking to follow you or replying to you privately. It doesn't hide your profile from member search, and it doesn't remove comments or files that were already delivered.

(b) Section 4, the closing sentence.

Current:

> What is never uploaded: anything in Solo; sessions you don’t share; notes you mark private; recordings or photos you don’t include; your score library; tasks; settings; and your block list, which stays on your device.

Proposed (the last clause goes; it is no longer true):

> What is never uploaded: anything in Solo; sessions you don’t share; notes you mark private; recordings or photos you don’t include; your score library; tasks; and settings.

(c) Section 8, "How long we keep it": a new row.

Current: no row.

Proposed:

> **Accounts you block** — Until you delete your account, or the other person deletes theirs. If you unblock someone, we keep a note that you did, so that a device you haven’t used for a while can’t put the block back.

What this must stay true to: one row per blocker and blocked account, with
the name seen and the dates; readable only by the blocker; an unblock marks
the row and keeps it; deleting either account removes it. Search is not
changed by a block. Posts need an approved follow, which the block removes.
Comments and files delivered before the block are not taken back.

**App Store privacy labels.** The journal in the person's own iCloud private
database, which we cannot access, is not something we collect. The profile
details are collected only through Connected and are already declared
(Name, Photos or Videos, Other User Content). The full mapping, with the
two additions approved 2026-12-13, is `docs/app-store-privacy-disclosures.md`.

## Terms of Use

**T1 — Section 1.**

Current:

> Études (Solo) is a private practice journal. It needs no account, everything stays on your iPhone, and anyone may use it.

Replacement:

> Études (Solo) is a private practice journal. It needs no account, everything stays on your device unless you turn on the optional iCloud sync, and anyone may use it.

**T2 — Section 2 or a new short section, "iCloud sync", after the Solo
description.**

New:

> iCloud sync is optional and off until you turn it on. When it is on, Études stores a copy of your journal, attachments, scores, profile and settings in your own iCloud account and keeps your devices the same. It uses Apple's iCloud under Apple's terms and your iCloud storage. It is not a backup: a deletion on one device is a deletion on all of them, and you remain responsible for backing up your device. We cannot see, recover or restore anything you store in iCloud. Turning sync off keeps what is on the device and stops transfers; what was uploaded stays in your iCloud account until you remove it. iCloud sync is separate from Études Connected and needs no membership; ensembles and other Connected features are not part of it. If you are a Connected member, a change to your profile made on any of your devices is also published to your Connected profile.

**T3 — Section 4, the "You are responsible…" paragraph.**

Current:

> You are responsible for what you share and for backing up your own device. Deleting your Connected account also erases all Études data on that iPhone, as the button says.

Replacement:

> You are responsible for what you share and for backing up your own device. Deleting your Connected account also erases all Études data on that device, as the button says; it does not delete a copy of your journal in your iCloud account from a time you had iCloud sync turned on, which stays until you remove it.

**T4 — Section 3 (subscription ending), the "If your subscription ends"
paragraph.** "your journal and everything on your iPhone stay exactly as
they are" remains true and iCloud sync is independent of the membership;
change "iPhone" to "device".

**T5 — Section 8 (liability), "Please keep your iPhone backed up, as we
cannot see or recover what is stored on it."**

Replacement:

> Please keep your device backed up, as we cannot see or recover what is stored on it or in your iCloud account.

**T6 — Section 6 (Safety on Études Connected), the blocking bullet
(B-51). Not published; needs Samuel's approval.**

Current:

> You can remove a follower, decline a follow request, delete comments on your posts, and block anyone. Blocking removes the follow in both directions and hides their posts, comments and requests from you.

Proposed:

> You can remove a follower, decline a follow request, delete comments on your posts, and block anyone. A block applies to your Connected account on all your devices. It removes the follow in both directions, hides their posts, comments and requests from you, and stops them asking to follow you or replying to you privately. It doesn’t hide your profile from member search, and it doesn’t take back comments or files they already received.

## In-app copy already in place (for consistency with the above)

- Profile section "iCloud sync" (was "iCloud sync (trial)" until
  2026-12-13). The toggle (shortened 2026-11-20; the app does not say what
  stays in iCloud when sync is turned off, so the policy text above is
  where that is said): "Sync with iCloud. Keeps your private journal,
  scores, profile and settings the same on your own devices. Not part of
  Connected." Turning it on asks
  once: "This device’s journal will be combined with the one in iCloud.
  Where an entry differs, the other version is kept under Displaced by
  sync. Something deleted on only one device may come back."
- About Études: "Turn on iCloud sync in Profile to keep your private
  journal in step across your own devices. It uses your own iCloud and is
  separate from Connected."
- Set-up card: "Already using Études on another device? Turn on iCloud sync
  to bring your journal here."
- The removal and deletion sheets (`ProfileView`) already say it: "It does
  not erase your private iCloud journal or the copies on your other devices.
  Sync is turned off on this device; if you enable it again, your journal
  can be downloaded again." (Connected deletion) and "Your private iCloud
  journal and your other devices are not changed. …" (device-only removal).
  P3 and P4 above say the same in the policy's words.


## App Store listing (draft, not entered)

One paragraph for the description, where it describes Solo:

> Your journal stays on your device. If you use Études on more than one, turn on iCloud sync in Profile and your private journal, scores and settings stay the same across your own iPhone and iPad, through your own iCloud. It is optional, off until you turn it on, included in the price, and separate from Études Connected, the paid membership for sharing. It keeps your devices in step; it is not a backup.

Check that nothing else in the listing says the journal exists "only on
this device" without that qualification, and that iCloud sync is not listed
among the Connected benefits.
