# Release checklist

The only task list. Tick items off here; put the reasoning in commit messages.
Owner is **S** (Samuel), **A** (agent) or both. Started 2026-09-22.

## Launch checklist (consolidated 2026-12-13, updated 2026-12-21)

What is left before public release, in one place. The sections below hold
the detail and the history; this table is the order of work. Classes:
**Blocker** (release cannot go without it), **Check** (should be seen
once; the concrete risk is stated), **Minor** (rests on tests or code
reading; a fault would be cosmetic or fixable after launch).

**Done 2026-12-13, not to be reopened:** B-51 applied and verified,
C-227 and C-228 closed, build 2148 with the outside TestFlight group, the
privacy policy and terms live at `etudes.app`, the App Store privacy label
published with eleven types.

**Open with Apple (not resolved by the beta being available):** App
Review case **103042082241** (how a reviewer passes the confirmed-adult
gate) and Feedback **FB25211228** (the stale self-declared answer, C-113).
Bring each reply back before anything is built on it.

| # | Item | Class | Owner | Evidence now | Done when |
|---|---|---|---|---|---|
| 1 | **Reviewer access through the adult gate** | Blocker for submission: a reviewer who cannot reach Connected can reject under 2.1 | S, then A | Enquiry sent, case 103042082241; no reply. Review notes drafted (`docs/app-review-access.md`). No bypass or demo mode exists | Apple has answered and the review notes say exactly how the reviewer gets in; anything Apple asks us to build is approved by Samuel first |
| 1a | **[Score markup and the shared drawing toolbar](#score-markup-and-the-shared-drawing-toolbar)** | Blocker for launch by product decision | A + S | Samuel approved the toolbar and local markup on Device B and iPad in Études Dev 2249, then private sync and Journal editing through Études Sync Test 2252 | Section B delivered, including Sketch improvements, editable ink, iCloud sync and PDF sharing. Section D passes on the candidate build |
| 1b | **[Connected video copy and sharing privacy](#connected-video-copy-and-sharing-privacy-c-75-c-319-c-320)** | Blocker for launch by product decision (2026-12-26) | A + S | Device B measurements in the Video Spike test app. Share-copy core built with generated tests. Feed publishing uses it (step 2), not yet checked on a device | Section B steps 3 to 7 delivered, one Codex round, and the acceptance clips pass on Device B, Device A and iPad |
| 2 | **Listing screenshots** showing the old home page | Blocker for submission: the listing must show the app as it is (2.3) | S takes them; A prepares the list | [Agreed mockup, copy and artwork](docs/app-store/README.md) for reference. Two simulator drafts in `docs/listing-screenshots/` | New iPhone 6.9-inch and iPad sets from the accepted build are in App Store Connect, approved by Samuel |
| 3 | **Final TestFlight checkpoint** (definition below) | Blocker: required before release (`CLAUDE.md`) | S on devices; A scripts and records | Build 2137's device run, 2026-12-13, same app code as 2148 | Every "repeat" row below passes on the build that will be submitted |
| 4 | **Standard-price paywall seen on a device** | Check. Risk: this is the screen everyone sees once the introductory offer is withdrawn, and Apple requires price, renewal and cancellation wording on it (3.1.2). The offer state passed; the standard state shares its code and has unit tests | S | Not seen. Unit tests only | On Device A, development-signed build: the tester whose offer was used on 2026-12-13 opens the paywall and both options show the full price, "renews automatically" and how to cancel. Changes no live offer |
| 5 | **About Études and Explore Connected** | Check that the examples match the final interface | S | Both guides built 2026-12-19 | Checked on Device B and iPad in Études (TestFlight) |
| 6 | **Xcode's privacy report** | Check. Risk is low: Apple accepted build 2148's manifests on upload, and they were read directly (below). The report is the same data in Apple's own format, kept as evidence | S (Organizer only) | Archive `Etudes 13-12-2026, 18.29.xcarchive` (2148) read 2026-12-13: the app declares the eleven types, each linked, no tracking, App Functionality; no tracking domains; AudioKit and swift-crypto declare no collected data. Matches the published label and section 9 of the disclosures file | Organizer → control-click the 2148 archive → Generate Privacy Report; the PDF shows one product with those eleven types and nothing else |
| 7 | **Leaving the paywall during sign-in** (C-218) | Minor. Risk: Apple's purchase sheet could appear after the person has left; Apple still asks them to confirm, so no charge without consent | S | `MembershipSelection` unit tests; not reproducible on 2026-12-13 because sign-in had already finished | Device A, development-signed, test account signed out of Connected, Settings → Developer → Network Link Conditioner on "Very Bad Network": Continue, go straight back, wait a minute, no purchase sheet |
| 8 | **Sign-in failure message** (C-214) | Minor. Risk: a confusing message on a failed join; nothing is charged | S | Unit tests only | Same set-up as 7: after the Apple sheet switch to aeroplane mode, tap Subscribe, see "Sign-in didn’t finish"; Sign In Again works once online |
| 9 | **A blocked person's Follow and reply alerts** (B-51) | Minor. The server refuses both (shown on production); only the wording on screen is unseen | S | Follow: a local-stack test shows the request taken back, the message set and no row. Reply: the test shows the failure and no server write; that the draft stays and the alert reads "Couldn’t Post" is from reading the code | With Samuel's agreement only, as in the two-device check: Device A's test account posts, his own account comments from Device B, then blocks the test account from Device B. On Device A: Follow shows the "isn’t accepting follow requests" alert; a private reply to that comment shows "Couldn’t Post" and keeps the text. Then unblock and re-follow. Nothing is deleted from his journal |
| 10 | **Launch-day reread** of the policy, terms, listing text and `etudes.app` | Check. Risk: a statement that stopped being true between now and release | S, with A's diff | Policy and terms published 2026-12-13 and verified against the approved text | Read once against the submitted build; "Solo is free" appears nowhere; date updated only if the text changes |
| 11 | **C-113, Apple's stale age answer** | Launch decision, not a blocker: it fails safe (an adult is refused, nobody under 18 gets in) | S | Reproduced 2026-12-13 on Device A, TestFlight 2137; evidence sent on FB25211228 | Apple fixes it, or Samuel decides to launch with the support wording as it is |

Observations, not on the list: the reply failure says only "Please try
again", and the "reply to N commenters" count still includes a member who
blocked you (both from reading the code; neither reveals the block).

**Also open, unchanged, in section C:** price £4.99, promo codes,
production notifications URL, production Billing Grace, Supabase Pro at
launch, support URL, age rating, Supabase DPA, ICO fee, App Review notes.
In section A: online safety paperwork, the children's access assessment.

### The final TestFlight checkpoint

One run, on the build that will be submitted. It must include the finished
score markup and Sketch changes (item 1a) and the illustrated guides (item 5).

- **Carried forward from build 2137 (2026-12-13), not repeated unless
  that code changes:** the timer panel, Show Tool Labels and thread chip
  on all three devices; the correctness pass
  (C-210 to C-226) on Device A; permission prompts; the paywall's offer
  state and purchase; blocking on one device and across two; the private
  sync checkpoint (closed after build 1949). The new score ink checks
  are specific to item 1a.
- **Home and Save** changed on 2026-12-19. Repeat the Home checks below
  on the next internal build.
- **Trim and rename (C-282, C-283)** on the next internal build, Device B
  and iPad, both in Études (TestFlight) with iCloud sync on. Use a new
  throwaway recording and wait for it to appear on both devices. On
  Device B, edit the saved entry, trim the clip, choose Replace, rename
  it and save the entry. On iPad, check the new title and play the clip
  to confirm the cut and shorter duration.
- **Star and privacy (C-270, C-279)**, changed 2026-12-16, for the next
  internal build. Simulator checks used synthetic attachments and an
  offline Feed. Live delivery remains to be checked.
  *Device A, Études (TestFlight), signed in to Connected, throwaway entries only.*
  1. In Session Review add a photo, a video and a recording. Star each
     in turn: one star at a time, and no eye changes. Tap each eye: no
     star changes. Both controls show on every attachment.
  2. Save with the star on a private attachment. Its thumbnail shows in
     the Journal; the post in the Feed uses a shared attachment instead.
     Reopen the entry: star and eyes are as saved.
  3. Edit that shared entry: make the starred attachment shared, save,
     then private again, save. Its star stays throughout.
  4. Repeat 1 and 2 in a Thought, and star and eye from the attachment
     viewer.
  5. Star a video too large to share and save. The post goes out
     without it.
  6. **Follower's Feed, from a second account on Device B, Études
     (TestFlight), same build.** Share an entry with a photo, a video
     and a recording, the star on the video: the follower's Feed shows
     the video. Move the star to the recording and save: the follower
     sees the recording. Make the starred one private and save: the
     follower sees the photo. A post shared before this build keeps the
     old choice until it is saved again.
  7. **Follower's Feed left open on Device B.** Share an entry whose
     only attachment is a starred recording. Make it private and save:
     after a refresh the follower's row has no waveform and no
     attachment count. Verified with an offline simulator row.
  8. **Session Detail.** A starred, shared photo shows star and eye
     side by side. Seen on the iPhone 18 Pro simulator, Debug.
  9. **Device A, Études (TestFlight).** Edit a shared Thought with a
     private photo. Change only its star or eye, then Cancel. The editor
     closes immediately and reopening shows the saved choices. Repeat
     with a change to the notes and choose Discard Changes. Finally save
     the eye change and verify the result on Device B, Études (TestFlight).
- **Device checklist for what is new since 2148** (C-229 to C-240,
  committed 2026-12-13). Build 2148 stays the outside group's build.
  **Build 2173 (`b50b5f7`) is on TestFlight, Internal Only**: uploaded by
  Samuel from the Organizer 2026-12-13 (archive `Etudes 2173 b50b5f7`),
  so it can never go to outside testers or to review. It has C-229 to
  C-238; C-240 (filter pills) came from its first device feedback and
  needs a later build. A build's number and commit are at the foot of
  Profile. "Seen" below means on the simulator, Debug build; nothing here
  has been on a device.

  *Device A, the candidate, throwaway entries only:*
  1. **First run (C-229).** With the Erase All row below: type a name
     and an instrument, leave the instrument in its field, Continue.
     Seen (iPhone 18 Pro and iPhone SE).
  2. **Picker then a quick tap (C-238).** Log a past session →
     Duration → Done, and tap anywhere on the editor at once. The editor
     stays open. Repeat with Start Time and Cancel. Seen after the fix.
  3. **Video limit (C-231). Passed on build 2185 (`e9448c5`),
     2026-12-14, Device A, Études (TestFlight), run by Samuel.**
     Record video and leave it.
     At 15:00 it stops by itself and shows "Recording reached the
     15-minute limit. You can review and save it."; the take plays and
     saves. No message when stopped by hand earlier.
  4. **Screen stays on for a score (C-235). Never observed** (a
     simulator does not lock). Auto-Lock at 30 seconds: open a score from
     the home page and leave it a minute (stays on); close it and leave
     the home page (locks); the same for a PDF opened from a journal
     entry; start an audio recording, open and close a score, leave it
     (stays on while recording). Put Auto-Lock back.
  5. **Streaks and totals (C-234).** Seen for the home page, summary,
     insight card and Year view. On a device: the Feed summary, on and
     off.

  *Device A signed in to Connected (see the constraint below):*
  6. **Save button (C-236).** Seen with Debug's Force Connected switch,
     nothing saved, at 390 and 375 points wide and at the largest text
     size, in both editors: "Save Privately" / "Save & Share",
     "Attachment stays private", "Attachments stay private", "1
     attachment to share · 1 private", "Private" beside Notes. On the
     device: share a throwaway entry with three attachments, one
     included ("1 attachment to share · 2 private"); all three ("3
     attachments to share"); then reopen it, turn sharing off and read
     "Saving removes the shared post and its comments." beside the
     switch before saving.
  7. **Narrowest layout (C-236). Not checked under 375 points.**
     Settings → Display & Brightness → Display Zoom → Larger Text makes
     the screen 320 points wide; with Larger Accessibility Sizes at the
     top, try **Log a past session**, then use **Save** on Home to open
     **New entry**. Read the save button and attachment line in each.
     Put both settings back. An iPad window dragged
     narrow is the other case.
  8. **Journal and Feed search (C-233, C-230, C-240).** Seen in the
     Journal: pills under the search field, wrapping at 375 points and
     at the largest text size, one pill removing only its own filter,
     Clear filters keeping the typed search. On the device, on a build
     after 2173: the same card in the Feed, the Thread, Ensemble and
     "One person" pills, Clear filters leaving the Journal/Feed choice
     alone, and the Feed's empty-result line. On Device A (TestFlight),
     check the same unread count on Home, then Feed in the Journal’s top
     bar, then People in the Feed card. Opening Journal should still show
     the journal. A pending request should stay counted until resolved.

  *Any syncing install, looking only:*
  9. **Other versions (C-237).** Seen on the simulator with four
     throwaway copies and the real restore code (Debug's
     `Debug.recoveryDemo_v1` flag): the introduction; "Edited on two
     devices", "Deleted on another device", "Changed on two devices";
     "Restore this version? It replaces the title and notes now in your
     journal." then "Restored", the copy gone from the list and the
     entry changed; the whole-version and profile questions, cancelled,
     with nothing changed; a deleted entry restored with no question and
     back in the journal; Dismiss removing a copy and leaving the journal
     alone. Tests only: the attachment, file, photo and score-title
     questions, and Restore of a whole version. On a device the row
     appears only when sync has kept something: if it is there, open it
     and read it, and Cancel any question. **Nothing is restored or
     dismissed on Samuel's own journal without his word.**
- **Too large to share (C-241, C-242), a separate check on the first
  build that has both** (the archive made 2026-12-14 after C-242; its
  number and commit are at the foot of Profile; not part of the 2173
  and 2175 checks above). **Install: Device A with the development-signed Release copy
  of the build, run from Xcode, with the Sandbox age setting and a
  Sandbox tester who is a Connected member, as for the join rows on
  2026-12-13.** Device A's TestFlight install cannot pass the adult gate
  (C-113), and "Études Dev" (Debug) cannot buy membership, so neither
  will do. Throwaway entries only. Seen on
  the simulator: the sheet with one and with two large videos, Trim
  cancelled, a trimmed copy that fits and one that does not, Share via…,
  Share Without These keeping every attachment. On the device:
  1. Share an entry with a video over 52 MB and a photo. Read the sheet;
     Share Without It; the post arrives with the photo only and the
     video is still in the entry.
  2. The same from **Save** on Home after a timed session.
  3. Trim from the sheet and Save Trimmed Copy: back in the editor, the
     copy shared, the original private, nothing posted until Save &
     Share.
  4. Share via… from the sheet, send or cancel, and return to the editor
     with the draft intact.
  5. A recording or imported audio longer than 25 minutes: the row gives
     its length and "limit about 24 min".
  6. A large PDF score (over 52 MB if one is to hand): it shares, as a
     picture of its first page.
  7. **Sending to a person, the whole way. Never observed.** From a
     saved entry, open the large video, Share → a person: the card
     appears before anyone is picked, with Trim, Share via… and Cancel.
     Trim and Save Trimmed Copy; the share starts again for the copy;
     pick the recipient and send; on the recipient's device the copy
     arrives and plays. Then in the entry: the original is still there,
     the copy is beside it, and the entry's Share with followers switch
     and every attachment's eye are as they were. (The recipient is a
     second Connected account; Device B is looking-only, so use a
     throwaway account on another install, or read the sent item from
     the sender's side if none is to hand, and say which.)
  7a. Scores → a long score → Share → Selected pages, two pages → a
     person. If the card appears (only with pages over 52 MB), Share via…
     must offer a two-page file, not the whole score.
  7b. **Stuck recording (C-242). No device step.** The notice and its
     three buttons were seen on the simulator through a Debug-only
     fixture (register row); a real one needs a recording whose
     converted copy defeats the length estimate. If one ever appears on
     a device, note the build and what it named.
  Record the build number, commit and install against each result.
  These are development-signed results: they stay separate from the
  TestFlight checks and do not close C-113.
  8. **Never observed:** the notice after an upload refuses a file
     ("“Name” wasn’t shared. It’s still in your journal."). It needs a
     file that passes the check at Save and is refused on upload.
- **Build 2185 (`e9448c5`) is on TestFlight, Internal Only**: archived
  2026-12-14 (`Etudes 2185 e9448c5.xcarchive`) and uploaded by Samuel
  the same day. Outside testers stay on 2148. It adds C-239 and
  C-243 to 2182 and nothing else. Reviewed by Codex from the code; the
  suite was run here only (1,594 tests, none failing).
  - **Attachment checks carried forward, not passed by being in this
    build.** Whatever is unfinished in "Too large to share" above may be
    run on 2185 with the same install: Device A, the development-signed
    Release copy run from Xcode, Sandbox age setting, a Sandbox tester
    who is a Connected member. Not Device A's TestFlight install (C-113)
    and not "Études Dev". Record build, commit and install against each
    result; a result from 2182 stands as a 2182 result.
  - **Build 2189 (`f7b5fc4`) is on TestFlight, Internal Only**:
    archived 2026-12-14 (`Etudes 2189 f7b5fc4.xcarchive`) and uploaded by
    Samuel the same day. It adds C-244 to 2185 and nothing else.
  - **Leave Connected for a held sign-in (C-244). Passed on build 2189,
    2026-12-14, Device A, Études (TestFlight), run by Samuel:** the row
    above the red button, Cancel changing nothing, confirming keeping
    the journal and turning the button into "Erase All Études Data",
    then the erase reaching first-run setup. **Not checked:** that the
    Device A Test account still exists on the server (from the code,
    leaving and the local erase send nothing). The steps were: Device A,
    Études (TestFlight), which
    holds the Device A Test sign-in and is refused by the adult check:
    Profile shows Leave Connected directly above "Delete Account & All
    Études Data". Cancel changes nothing. Confirm: the journal is still
    there, the row is gone, and the button reads "Erase All Études
    Data". The Device A Test account must still exist afterwards (sign
    in again on the development-signed copy, or read the backend). Do
    not tap the red button before leaving.
  - **First-run Continue and the long-press hints (C-239, C-243), a
    separate short list.** Seen on the iPhone SE simulator only.
    1. **Device A, Études (TestFlight), throwaway setup:** with Display
       Zoom on, and again with large accessibility text, the instrument
       keyboard open: Continue is fully reachable, and accepts a typed
       instrument without Add.
    2. **Device A, Études (TestFlight):** an existing install gets the
       hints again. Drone, Metronome and beat grouping each show once
       per visit, return on a later visit until that long press is
       used, then stay away.
    3. **Device B and iPad, Études (TestFlight), looking only:** the
       hints do not overlap controls or move the layout, with Show Tool
       Labels on and off.
- **Build 2219 (`7a4b235`) is on TestFlight, Internal Only**: archived
  2026-12-18 (`Etudes 2219 7a4b235.xcarchive`) and uploaded by Samuel
  the same day. Outside testers stay on 2148. It carries the design
  studies up to 12B (players, trim editors, detail viewers, Insights,
  Scores and Manuscript, Journal and Feed cards, inline Feed playback)
  and C-280 to C-287. It is the "next internal build" for the Home,
  trim and rename, and star and privacy checks above. Suite run here:
  1,784 tests, none failing. Device A holds the development-signed
  Release copy of the same build (C-113); the Connected rows run there.
- **Build 2226 (`eac09cf`) is on TestFlight, Internal Only**: archived
  2026-12-19 (`Etudes 2226 eac09cf.xcarchive`) and uploaded by Samuel
  the same day. Outside testers stay on 2148. It adds to 2219: sharing
  controls hidden on private entries and the new welcome screen (12D,
  13), Feed videos in the Journal player layout (12C, C-290), renewal
  of an expired video link on Play (C-291), the repeat-sign Home button
  (C-292), the illustrated guides, "Save" and the Home layout (C-293 to
  C-295), and the Lists keyboard fix (C-296). Suite run here: 1,794
  tests, none failing. Seen on a device so far only in Études Dev,
  except 12C, which Samuel ran live on build 2222.
  **Before this commit goes to outside testers**, on Device B and iPad
  in Études (TestFlight): the trim and rename sync check above (C-282,
  C-283), a post's video played after six minutes (C-291), and one look
  at Home, both guides and a List. On Device A, development-signed
  2226: the rest of the star and privacy rows and an update to a
  published attachment. An outside build needs its own upload of the
  same commit; an Internal Only upload cannot be released to them.
- **Build 2236 (`602fb5e`) is on TestFlight, Internal Only**: archived
  2026-12-20 (`Etudes 2236 602fb5e.xcarchive`) and uploaded by Samuel
  on 2026-12-21. Outside testers stay on 2148. It adds to 2226: the
  movable video recorder controls and rotate in review (C-297, C-298),
  opening audio files from Files and other apps (C-299 to C-301), and
  recalled A–B points and the Signalsmith player with the speed wheel
  and smoothed loops (C-302 to C-307). Suite run here: 1,828 tests,
  none failing. Samuel passed the listening tests on Device B and iPad
  in Études Dev, build 2235, which has the same app code.
- [ ] **External audio and playback (C-299 to C-307).** On build 2236,
  run these alongside the outstanding 2226 checks above before sending
  these changes to outside testers.
  1. **Device A, Études (TestFlight), throwaway clips only.** From Home
     choose Audio → Open audio… and pick an MP3 in Files. Open an M4A
     from another app too. Each opens paused without starting a timer,
     creating an entry or asking for microphone access.
  2. **Device A, Études (TestFlight).** Set A–B after Play and use Save…
     to keep the clip privately. Repeat with Attach during a session,
     then Finish and save. Each entry has one copy. Reopen on Device A
     at 1× with the points visible and looping off. Resume the loop,
     clear it and check that the points stay cleared on reopening.
  3. **Device B and iPad, Études (TestFlight), playback only.** Zoom
     and loop a recording in the Journal and in People → Shared with you.
     Listen to short and long loops on a sustained note. Drag the wheel,
     step through 0.95×, 1× and 1.05×, then mute, change speed and unmute.
     Check for clicks, skipped notes or a moving loop boundary. Change
     speed on a video and check picture and sound stay together.
  4. **Device B and iPad, Études (TestFlight).** During slowed playback
     and a 1× loop, disconnect headphones or interrupt with Siri.
     Playback should pause and stay paused until Play.
- **Repeat on the final build:** section D's first eight rows (first join
  with a fresh Sandbox tester, share and unshare across devices, report
  and the word filter, account deletion lapsed and active, Erase All on a
  disposable install, backup and restore, the smoke test, the iPad
  differences), the score markup and Sketch row in section D, a look at
  both guides and one pass over the home page on each device.
- **Constraint:** Device A's TestFlight install cannot pass the adult gate
  while C-113 stands, so the join, deletion and paywall rows run on Device
  A with the development-signed copy of the same build and the Sandbox age
  setting, as on 2026-12-13. Device B and the iPad stay looking-only.
- **Adult gate, Group AG** (`docs/qa-plan.md`): repeat only AG0's probe,
  to record whether Apple's answer has changed.

## A. Decisions (Samuel)

- [ ] **S — Online safety paperwork.** Drafted 2026-09-23 (Desktop): risk
  assessment v2, online safety policy, Terms of Use, privacy policy, and the
  legitimate-interests assessment. Remaining: send the solicitor pack; confirm
  the risk ratings; approve and date each document; **register SD Songs
  Limited on the NCA's CSEA Industry Reporting Portal**. Done: takedown and
  suspension tests passed, and the support auto-reply is live (both
  2026-09-23; commands in `supabase/README.md`).
- [x] **S — Adult-access decision: risk-based approach (option 3), decided
  2026-10-15, watching for Apple's UK measures (option 2).** Simkins advice
  (2026-10-15): Apple's Declared Age Range, including "confirmed", is helpful
  evidence but not a sufficiently certain basis to conclude children can't
  access Connected (no visibility of the method used; UK not among Apple's
  enhanced-verification regions; Ofcom's Aylo/Pornhub investigation shows
  responsibility stays with the provider). Options: (1) a recognised highly
  effective age-assurance provider; (2) wait for Apple in the UK; (3) proceed
  on Apple's signal, with enforcement risk "materially lower" for a service
  like Connected. Chosen 3, because Connected isn't broadcasting: members are
  seen only by people they approve and see only those they follow. Revisit if
  Apple extends its measures to the UK, Connected grows, or Ofcom guidance
  changes. Solo confirmed outside the OSA. Fee at the upper end, so any
  further call or question is charged by time.
  **Follow-up advice 2026-10-16** (on the Apple UK age-confirmation update;
  not charged): Apple's guidance now confirms age confirmation applies to UK
  accounts (credit card, ID, in some cases account information), which
  removes their earlier concern that the UK wasn't covered. Accepting only
  Apple-`confirmed` adults and sending everyone else to Solo **materially
  strengthens** the risk-based approach; they put the risk as **extremely
  low**. They still won't call `confirmed` highly effective age assurance:
  per Ofcom's Pornhub investigation, the provider must satisfy itself through
  due diligence and testing. That evidence so far: the 2026-10-16 device QA
  (`docs/qa-plan.md` Group AG), C-113 and Apple Feedback FB25211228.
  Added to both assessment drafts on 2026-10-16 (backups
  `.before-followup-advice.docx.bak`): the advice and the testing in the
  children's access assessment (Stage 1 and Method), and in the risk
  assessment's "Age position", whose stale "development build" paragraph now
  says the gate is built.
  **Earlier record:** solicitor engaged 2026-10-07. Scope
  accepted: short email answers on (1) age assurance, (2) whether Solo is
  outside the OSA, and (4) the privacy policy and terms **for OSA compliance
  only**, plus practical steps to comply if Apple's Declared Age Range isn't
  sufficient. Fee estimate £1,000–£2,000 + VAT; asked them to confirm no more
  than £2,000 + VAT without approval, and for a separate estimate for a UK
  data-protection and consumer-rights review of the policy and terms (to
  decide after the Scope findings). Q3 (risk ratings), Q5 and Q6 not
  instructed. Apple's two support replies and documentation findings were
  sent with the acceptance. Fee cap of £2,000 + VAT without written approval
  confirmed. Onboarding: ID, proof of address, two confirmations (beneficial
  owner per Companies House, checked 2026-10-07; not a PEP), signed
  engagement letter and £1,000 + VAT on account. Advice expected early to mid
  the week after onboarding completes. **Engagement letter received
  2026-10-08** (Simkins LLP; Stephen Cartwright, supervised by Helena
  Franklin; client partner Euan Lawson): scope as agreed, fees £1,000–£2,000
  with the £2,000 + VAT cap in writing (fees only; small charges such as the
  AML check are extra), £1,200 on account. Liability limited to £3m and 3
  years (standard). Confirm their bank details by phone before paying.
  **Data-protection and consumer review of the policy and terms: deferred.**
  The red-flag review (no redrafting) was quoted at £2,500–£3,000 + VAT,
  excluding follow-ups. Samuel doesn't want that spend at this stage; revisit
  after the OSA findings, or after launch revenue. Meanwhile, cross-check the
  privacy policy against the ICO's free privacy notice generator.
  Connected launches 18+ only (settled). The question: is Apple's
  Declared Age Range (including the confirmed adult signal on iOS 26.5)
  adequate to conclude children cannot access Connected? If not, what is the
  minimum that is? Take the risk assessment
  (`Etudes-Ofcom-Risk-Assessment-v2-DRAFT-2026-09-23.docx`), not the old 13+
  legal packet. An "18+" line in the terms does not by itself settle it.
  **Apple asked directly** (Developer Support case 102970072468): what an 18+
  result establishes, self-declared versus checked, `checkedByOtherMethod`,
  accuracy evidence, server verification, and whether results change. The
  reply only pointed to the App Store age rating, so none of it is answered
  yet. Next: ask for escalation to Developer Technical Support, or post on
  the Developer Forums. Tell the lawyer either way. **Apple's docs answer part
  of it** (AgeRangeDeclaration, checked 2026-09-26): current values are
  `selfDeclared`, `guardianDeclared` and `confirmed` ("a scrutinized method,
  like a credit card or government ID"). The granular `paymentChecked`,
  `governmentIDChecked` and `checkedByOtherMethod` ("unspecified method") are
  deprecated. So the app can tell self-declared from confirmed, but not which
  check was used. The forums (~90 threads) have no Apple-engineer answers.
  Sharpest question for the lawyer: is accepting only `confirmed` 18+ (which
  would need iOS 26.5 for joining Connected) adequate? **Apple's second reply
  (2026-09-29):** confirms bracket plus "how set" metadata, and says higher
  checks (credit card, ID) are routed in regulated regions (Utah, Texas,
  Louisiana, Brazil, Australia, Singapore). The **UK isn't listed**, so many UK
  adults may only ever be `selfDeclared`, and "`confirmed` only" could exclude
  them. No mention of accuracy evidence, server verification or later
  changes. If the lawyer leans towards "`confirmed` only", measure how often
  UK accounts come back `confirmed` with a temporary beta readout first.
  Apple's overview adds: the data is user-declared and "may be" confirmed;
  "You are solely responsible for ensuring compliance"; the system may
  override age gates by region; and the result is on-device only, with no
  server-verifiable form, so the server must trust the app's report.
- [ ] **S — Fallback.** If the legal answer stalls, would you ship Solo first and
  add Connected in an update? (Solo has no user-to-user content.)
- [x] **S — Private sync is available to the public at launch, off by
  default: decided 2026-12-13**, subject to the outstanding device
  acceptance checks (section C, "Private sync on the shipping
  configuration", and section D). This does not reopen the closed
  implementation review (section E lists its four qualifications). The
  app says "iCloud sync", no longer "(trial)": the person's private
  journal between their own devices, separate from paid Connected, with
  the confirmation before it is turned on kept. It is not described as a
  backup, and turning it off is not described as deleting the iCloud
  copy. **S still to do:** apply the policy and terms text in
  `docs/sync-trial/policy-drafts-icloud-sync.md` to the Desktop drafts
  and publish; paste its listing paragraph into App Store Connect.
- [x] **S — Manuscript sketches stay editable across your own devices:
  decided 2026-11-20.** A sketch synced to another of your devices, or
  restored onto a replacement device, reopens as editable ink. Sharing
  with other people stays a clean, viewable PDF. How: the PDF itself
  carries the drawing and the paper settings, so a sketch is one file and
  the existing attachment sync, conflict and Restore paths apply as they
  are. No sync redesign, no schema change, no reopened review. Subject to
  the spike (section B, step 3); if it fails, report the concrete failure
  and the smallest alternative before building a fallback.
- [x] **S — Score markup and improvements to Sketch ship at launch,
  decided 2026-12-21.** This supersedes the 2026-11-20 deferral of the
  2026-10-16 proposal, reaffirmed on 2026-12-13. Musicians can write on
  an existing score using the same toolbar as Sketch. Sketch remains
  single-page. The [implementation plan](#score-markup-and-the-shared-drawing-toolbar)
  in section B replaces the original scope and estimate.
- [x] **S — Pricing: decided 2026-10-09.** Études is a **paid download at
  £4.99** (pay once for what runs on the device; subscribe for what runs on
  the servers). Connected stays a subscription, and only works if you own the
  app, which a paid download guarantees with no code. Founding 500 is
  unchanged. Native iPad, Sketch and score markup are included at launch.
  Later app upgrades are included for owners. Keep them out of launch
  marketing and announce each when it ships (decided 2026-10-09).
  Never say "free forever" or "first N downloads free". Give promo codes
  deliberately to beta testers, teachers and a few reviewers. If paid
  downloads look weak, a normal update can offer a free download, trial
  and one-time unlock (£6.99 considered). Listing copy never names other apps.
- [x] **S — Aggregate storage abuse (B-46): decided 2026-09-25.** No
  per-member quota at launch. Keep the spend cap on, and check usage weekly
  after launch (query in `supabase/README.md`, downloads in the dashboard).
  Build an enforced quota only if usage shows a need.
- [x] **S — Sharing withdrawal guarantee: accepted as a known limitation**
  (2026-09-23). Not a product promise. In rare cases a share that reaches the
  server after a withdrawal can bring a post back for followers. The owner's
  own feed keeps showing it as unshared, so they wouldn't notice. Any later
  save with Share off sends a fresh withdrawal and removes it. S1-Y/S1-Z are
  not built. Background: `docs/history/phase-6-sharing-repairs-scope-2026-09-22.md`.
- [x] **S — C-97 / C-99 accepted as known limitations** (2026-09-23). C-97: rare
  wrong or missing audio in video if an external mic drops or iOS resets
  audio mid-take (interruption handling itself is fixed and device-tested).
  C-99: a very fast burst of attachments could in theory lose track of one
  before saving. Revisit only if seen in testing.

## B. Build (agent)

- [x] **A — Guideline 1.2, all four parts, proportionate.** Built 2026-09-22 (`MOTIVO/Moderation.swift`). Device QA passed 2026-09-23 on Release installs A + B (report, both filters, block, offline block/retry, unblock). Badge fix `8cbcd8e` device-checked. Support mailbox set up and receiving. See
  [Apple Guideline 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content).
  - Filtering: a small objectionable-word filter on posts and comments.
  - Report: an action on posts, comments and profiles. Reports open a
    prefilled email to support.
  - Block: belongs to the Connected account and applies on every device
    the member signs in on (B-51, applied 2026-12-13; it was per device
    when first built). It removes the follow in both directions, hides the
    person's requests, comments, posts and sends, and the server refuses
    new follow requests and private replies across it.
  - Published contact details: a support email in the app and on the web.
  - Process (S): act on reports promptly (App Review usually expects about 24
    hours; check the current wording). Hide content or suspend accounts from
    the Supabase dashboard. No moderation tooling.
  - Contact: reports and Contact Support go to `support@etudes.app` (set up
    and receiving, 2026-09-23).
  - **Open question, not settled by publishing the terms (reviewed
    2026-12-13):** does App Review expect a person to *accept* terms that
    forbid objectionable content before joining Connected? Today the app
    links the Terms of Use at the foot of the join screen
    (`MembershipSelectionView`, `LegalLinksFooter`) and in Profile; nothing
    asks for agreement and no acceptance is stored. Guideline 1.2's own
    text lists filtering, reporting, blocking and contact details, all
    built. Reviewers have also been known to ask that users agree to such
    terms (from general knowledge, not checked against a current source on
    2026-12-13). No acceptance screen is to be added without a proposal
    Samuel has approved. Cheapest answer if one is wanted: a line above the
    Subscribe button, "By joining you agree to the Terms of Use", which
    Apple's purchase sheet then confirms. Worth raising on case
    103042082241 only if Samuel chooses to.
- [ ] **A — Adult-only gate for Connected** on Apple's Declared Age Range
  (risk-based approach), replacing the 13–17 pathway. Refuse anything under 18
  and fail closed to Solo; never gate account deletion. **Decided 2026-10-15:
  accept only `confirmed` adults.** Most UK adults pass automatically (account
  age or a credit card on file); anyone else is told how to confirm ("Confirm
  you're 18+ in Settings → [your name] → Personal Information → Age
  Confirmation, then try again"). `.confirmed` needs iOS 26.5, so devices on
  26.4 get "update iOS to join Connected". Solo is unaffected. Self-declared or
  guardian-declared 18+ is refused.
  **Must also keep an anonymous count of joins refused as under 18** (a
  number only, no user id). It's the evidence the children's access
  assessment relies on at its reviews. It needs a small server-side counter,
  so it gets a single round of Codex review.
  **Progress 2026-10-15.** Client built (not device-tested): the pure rule
  (`ConnectedAgeGate`), Connected mode gated on a confirmed adult on this
  device, re-checked at launch, foreground and sign-in for Connected
  identities only, join refusal and Profile's paused notice with Try Again,
  and the 13–17 client code removed. Server **applied to production
  2026-10-15** with Samuel's approval, after local rehearsal and one Codex
  round (one finding, fixed: rollback locks the counter first): the
  anonymous `connected_age_refusals` counter (month, reason, count; an
  indicator, not an audited figure) and `account_privacy_upsert_v1` limited
  to `band_18_plus`. Read back: final row as expected, anon can't read the
  table, counter empty, 2 privacy rows, 0 teen rows. Apply/rollback in
  `supabase/sql/2026-10-15-adult-gate-*`. The app counts refused join
  attempts anonymously (public anon key only; launch re-checks not counted).
  The count is an **indicator, not an audited figure** (attempts, not people;
  inflatable). Privacy: the policy draft's "Age" row is replaced (2026-10-15,
  backup `.before-adult-gate.docx.bak`); label recommendations are in
  `docs/app-store-privacy-disclosures.md` §8 (S to decide). Accepted limits: C-112.
  **Device QA 2026-10-16** (`docs/qa-plan.md`, Group AG result): refusal
  and count pass on Device A; Device B (confirmed) passes after a re-check
  loop fix (`927c336`); sandbox age fixtures were ignored, so the under-18
  and paused rows rest on unit tests. **Found C-113**: after confirming,
  Apple kept returning the old self-declared answer, so the copy now asks
  people to confirm before Continue and the refusal points to Support
  (`ffd3b87`). Apple Feedback **FB25211228** filed. Retried on Device A
  on 2026-10-18, 2026-11-29 and 2026-12-06: still the stale answer each
  time (C-113). Apple asked for a sysdiagnose; one holding the answer
  was captured and sent on 2026-12-06. **Left:** Apple's reply; Samuel's
  decision on launching with C-113 open if it is not fixed; Group AG on
  the final build (section D); then remove the diagnostic log
  (`a5f881d`), which Apple's engineers are now being pointed at. Test
  refusals in the production count, to discount at the assessment's
  reviews: 15 in October 2026, at least 1 on 2026-11-29 and 1 on
  2026-12-06.
- [ ] **S — Approve the children's access assessment.** Drafted 2026-10-15
  (`ETUDES legal documents/Etudes-Childrens-Access-Assessment-DRAFT-2026-10-15.docx`),
  following Ofcom's April 2025 guidance and record template. Stage 1: yes
  (no highly effective age assurance). Stage 2: child user condition **not
  met**, a reasoned judgement under the risk-based approach (paid app plus
  subscription, adult positioning, Apple 18+ gate, approval-only design, no
  browsable content, no evidence of child users), acknowledging that music
  appeals to children and pre-launch evidence is thin. Must be completed
  within three months of launch. **Early review three months after launch**
  using the refused-join count and support reports, then at least annually.
  Triggers include Apple extending enhanced verification to the UK (which
  could make Stage 1 "no"). If the conclusion ever becomes "met", the
  children's risk assessment and safety duties apply, and opening Connected
  to 13+ with the existing teen protections becomes worth considering.
- [ ] **S — Recurring: watch Apple's UK age confirmation.** **Finding
  2026-10-15:** Apple has asked UK users to confirm they're 18+ since iOS 26.4
  (March 2026; Ofcom welcomed it), a fact both Apple Support and the
  solicitors' advice missed. Methods (support.apple.com/en-gb/125662): how
  long you've had an Apple Account, a credit card on file or added (not
  debit), or a passport/driving licence/ID scan. Unconfirmed users keep child
  safety settings and can't download 18+ apps. Samuel's account shows
  "Confirmed 18+" by account age. It supports the risk-based approach but
  isn't highly effective: account age isn't on Ofcom's list, and apps can't
  see which method was used. Recorded in both assessments. Not sent to the
  solicitors; decide after the readout test, and if sent, cap the reply
  (e.g. within £300 + VAT). Check every month or two for changes, such as
  Apple dropping account age or telling apps the method.
- [x] **A + S — Age readout test, done 2026-10-15.** On Device B (iOS 27,
  build 1789 · 631257e), Samuel's UK account ("Confirmed 18+", by account age)
  returned **"Range: 18 to none · Set by: confirmed"**. So Apple's UK
  confirmation, even account-age-based, reaches apps as `.confirmed`. The
  readout was removed as a verified pure deletion (app source identical to
  `631257e^`).
- [x] **A — Documents updated for the legal advice** (2026-10-15; previous
  versions kept as `.before-advice.docx.bak` in "ETUDES legal documents").
  Terms: proactive-technology disclosure (s.10(7)), the complaint categories
  (s.21) and the right to claim for breach of contract (s.72). Privacy policy:
  a child-friendly Solo section (ICO Children's Code). Risk assessment: the
  decision recorded, child users "Possible", grooming Medium (adds no
  measures), and a children's access assessment to do.
- [x] **A — Align the server upload limit to 50 MiB (B-45).** Decided
  2026-09-24: 50 MiB per file at launch. Oversized files can't be published
  (trim, replace or keep private); no automatic video compression in v1. Set
  the `attachments` bucket's `file_size_limit` from 150 MiB to 52428800, as a
  migration plus a guarded production statement. Production database change,
  so one Codex review round. Prepared and rehearsed locally 2026-09-24:
  `supabase/migrations/20260924120000_b45_attachments_upload_limit.sql`, apply
  and rollback in `supabase/sql/2026-09-24-b45-upload-limit-*-production.sql`,
  check `supabase/tests/b45/check-upload-limit.sh` (50 MiB accepted, 50 MiB + 1
  refused, guards hold; cleanup restores the bucket even if the check fails).
  Codex review 2026-09-25: no objection, subject to the project-wide limit
  (section C, Pro upgrade). **Applied to production 2026-09-25** with
  Samuel's go-ahead; read back `attachments` = 52428800, still private, 14
  MIME types, 16 objects, `avatars` unchanged.
- [x] **A — R1-a:** don't acknowledge an unsent simulated withdrawal
  (`SessionSyncQueue.swift`, client-only, small). Cheap insurance, not a
  blocker. Done 2026-10-18: held instead (C-115).
- [x] **A — Real build numbers.** A "Stamp Build Number" script sets the build
  number to the git commit count and records the short hash. Both show at the
  foot of the Profile page, e.g. `Version 1.0 (1747 · abc1234)`. When uploading,
  leave Xcode's "Manage Version and Build Number" option unticked so the number
  stays tied to the commit.
- [x] **A — Privacy Policy and Terms of Use links in the app** (Apple 5.1.1,
  3.1.2): Profile's Account card and the membership screen, pointing at
  `etudes.app/privacy` and `etudes.app/terms`. Device-checked 2026-09-23. They
  work once those pages are live. Also add both URLs in App Store Connect.
- [x] **A — Code coverage in Release.** Not an issue: an Archive has no coverage
  instrumentation. Only plain `xcodebuild build` runs added it.
- [ ] **A — Any copy changes** from the legal decision and the 1.2 work (About,
  Explore Connected, refusal text).
- [x] **A — "Tell someone about Études" share button** (decided 2026-10-09,
  built 2026-10-18). "Tell Someone About Études" in both Profile Account
  cards opens the share sheet with the App Store link
  (`LegalLinks.appStore`) and Samuel's wording; Connected members also see
  that they're found by name only if "Let other members find you" is on. No
  contacts, no backend. The Connected introduction now says you can send a
  link from Profile, not "invite". The "sketch" line in About was already
  gone. Checked in the simulator; not yet on a device. Private invitations
  stay post-launch (section E).
- [x] **A — Save spontaneous recordings as a thought** (scoped 2026-10-11,
  built 2026-10-11, **not device-verified**). Part A: idle shows **Start
  Timer** alone; running and paused carry one **Reset**, whose card offers
  "Reset timer" (time only, draft kept) or "Reset and discard draft" (the old
  confirmed whole-draft discard, named truthfully) when attachments are
  staged; with none, Reset just resets. Never a second control on the timer
  row (Samuel, 2026-10-11). One shared "started since reset" check (a persisted start
  marker plus running/elapsed evidence) drives the "+" actions, Save thought
  and the timer card, so a pause under one second no longer looks idle. Part
  B: with media staged and no practice started, a **Save Thought** button opens
  the thought editor with the media carried in (copy; originals kept); after
  the durable local save the timer consumes exactly the committed ids, inside
  the editor's finalisation and independent of the sharing alert. The button
  is text only, slate blue-grey, last on the page beneath the attachments
  card. Also fixed
  on the way: the editor's thumbnail flag for a newly staged photo, trimmed
  video declared as MOV after a trim in the editor, and id-keyed titles for
  audio/video saved through the editor (C-108 to C-110). Known boundary:
  the Core Data save and the staging consumption are not one step (C-111).
  **Refinements 2026-10-11 (not device-verified):** in Thought mode the
  editor orders Attachments → Thread → Time → Notes when media came in from
  the timer (a written thought keeps Thread → Time → Notes with the attachment
  controls after), sharing after Notes, and the one save action is in the
  toolbar. A thought made from Home (Save… or Add a thought) closes
  back to the timer with a quiet "Thought saved · View" notice; View opens
  the entry in the existing detail view. Other editor entry points keep their
  navigation. In the journal, a thought with no written heading takes a
  member-given recording title as its heading; a generated name is not one,
  and an unnamed thought has no heading. The month card then carries one
  quiet kind indicator on its date line (with a count when there are
  several); the week card keeps its date, preview and favourite control
  (`ThoughtMediaSummary.swift`).
  **Onboarding for capture (2026-10-11):** first launch no longer opens the
  "+" panel; one-word captions (Audio, Photo, Video) sit under the recorders
  until each is used once (since 2026-12-13 they stay, under Show Tool
  Labels); About leads with capture and saving, explains the timer,
  Finish and adding an entry, and no longer says "sketch";
  Profile's navigation rows are tappable across their full width; the
  unreachable Voice Memos
  and Camera help sheets are removed.
  Tests: `SaveThoughtHandoffTests`, `C84SessionPreservationTests` (updated);
  also corrected the `P6I01SaveOrderingTests` pin that C-107 had left stale.
  Simulator smoke check passed 2026-10-11 (iPhone 17 Pro, iOS 26.5, Debug,
  fresh install): record → Save thought → journal with "Thought saved";
  clip consumed and stays gone after relaunch; second clip saves as another
  thought; Start → Reset timer (confirmed) keeps the clip and shows Save
  thought again. Device QA still to do (Device B, Études Dev, test data only): the
  verification list in the scope — clips → Save thought (audio, video, mixed,
  rename, trim, subset, cancel/relaunch), Start → Reset timer while running,
  paused and within one second, Discard draft before and after Start, the
  largest supported video, VoiceOver, large text and Reduce Motion.
- [x] **A — "Show Streaks and Totals" switch** (decided 2026-10-09;
  surfaces approved and built 2026-12-13, C-234). Profile → Settings,
  **off on new installations** from build 2200 (C-258). Upgrades keep the
  previous setting, including the old default. With totals off, Home shows
  no total and no Insights link (C-264). Journal Week, Month and the Feed
  hide their summaries. The Practice Insight card is hidden. Journal Year
  always shows the annual total and each active month's time, details and
  bar (C-327). Insights, search, filters and entry times remain available.
- [x] **S — Five proposals from the 2026-12-13 polish pass**, all
  approved by Samuel and built the same day: journal search (C-233), Show
  Streaks and Totals (C-234), screen on for an open score (C-235), "Save
  Privately" / "Save & Share" (C-236), sync recovery as "Other versions"
  (C-237). The approved drawings for the last two are in
  `docs/mockups/sharing-scores-sync-proposals.html`. What is still to be
  seen on a device is in the final-checkpoint list.

- [ ] **A — iPhone Duo compatibility before launch** (decided 2026-10-11).
  iPhone Duo (Apple's foldable) goes on sale 23 October 2026 on iOS 27.1.
  Apps built with the iOS 26 SDK sit centred with empty space on its inner
  display; from April 2027 every submission must use the iOS 27 SDK and
  include iPhone Duo screenshots. So switch the launch build to Xcode 27.1
  (iOS 27.1 SDK; Duo simulator in Device Hub), run Apple's "get my app ready
  for iPhone Duo" check, and fix the flagged patterns: `UIScreen.main.bounds`
  in `AddEditSessionView`, `PostRecordDetailsView` and three charts in
  `MeView`; the phone-idiom check in `MediaTrimView`; review the
  interface-orientation reads in `CameraCaptureView` and `VideoRecorderView`
  (capture rotation, probably fine). Make today's iPhone layout sit well on
  the unfolded screen (capped width, centred, nothing stretched) and check
  the vertical tab and tool bars the 27.1 SDK brings. Test folding and
  unfolding with the timer running and during a recording. This is iPhone
  compatibility, not iPad work; the iPad adaptation ("iPad and the
  manuscript sketch at launch", below) shares it. Apple: [prepare](https://developer.apple.com/iphone-duo/prepare/),
  [submission news, 5 Oct 2026](https://developer.apple.com/news/?id=kkphp5qo).
  **Progress 2026-10-18:** the flagged patterns are fixed without Xcode 27.1:
  sizing now follows the app's window (`WindowMetrics`), not the screen, and
  `MediaTrimView` uses the compact height size class instead of the device
  kind. The capture orientation reads only set recording rotation, so they
  stay. On iPhone the window is the screen (checked on the simulator by
  `WindowMetricsTests`), so the iPhone layout is unchanged.
  **Started 2026-11-29 on the Duo simulator** (Xcode 27.2, iOS 27.2,
  Debug). Its screens are 466 x 678 pt folded and 951 x 669 pt unfolded,
  each with the system's status strip down the trailing edge, which the
  app keeps clear of. Unfolded is a roomy window: the Timer takes the
  side-by-side arrangement, an opened tool beside the buttons.
  *The Timer on a short screen* (Samuel: "sitting too low" on both
  screens). The resting page was about 130 pt taller than either
  screen, so "+" and Save Thought were below the bottom edge. Samuel
  was shown two versions on the simulator and chose the first: closed up
  and tightened, over drawn slightly smaller. In a window under 720 pt
  tall (`TimerPageArrangement.isShort`: both Duo screens, and an iPhone
  SE; the shortest other iPhone has about 760) the thread-suggestion row
  and the instrument and activity names take space only while they show
  something, and the sections sit 12 pt apart, not 16. So the buttons
  start under the top bar, and move down when chips or the names
  appear. The panel beside the column follows the first button and
  stays level with it. Taller windows are unchanged (95 pt above the
  first button, as before). Seen on the simulator: the resting page fits
  on both screens with "+" in view; the names showing; the metronome
  open beside the column unfolded, and carried into the column by a
  fold with nothing lost.
  *Other pages, same day, simulator.* The Journal, an entry page and the
  entry editor on both screens: each keeps to its column unfolded and
  is the phone layout folded, and folding or unfolding with the editor
  open keeps the page and what is in it. Unfolded, the system puts an
  entry page's Back and Edit in its own vertical bar on the trailing
  side, under the clock; that is the system's doing and nothing is
  covered. With the timer running, folding and unfolding leaves it
  running on the same page (00:03 folded, 00:17 unfolded, 00:36 folded
  again). The Journal's list stops short of the bottom edge on both
  screens, as it does on an iPad and did before the new SDK: not the
  Duo's doing. *Later the same day:* the review page (a full sheet
  folded, a centred panel unfolded), Profile (in its column, Back in
  the system's bar) and the paper chooser and sketch pad are right on
  both screens; a line drawn by finger unfolded is still there after
  a fold, and Cancel asks before discarding. *A fold during an audio
  take:* begun folded, it went on recording through the unfold (00:04
  to 00:17) with the recorder kept in the column where the take began;
  stopped at 00:28 it was still held, and once it was deleted the
  recorder moved beside the buttons, level with the first.
  *The Connected pages, 2026-12-06, simulator.* Reached through the
  app's local test mode (Debug, a simulated account; no server, so an
  empty feed and one's own entries only): the Journal and Feed switch,
  the Feed, the People panel and Comments on one's own entry ("No
  comments yet") are a full sheet or page folded and a centred panel
  or column unfolded, and the People panel keeps its place through a
  fold. **Unverified, for want of the hardware or an account:** a real
  Duo; a fold during a video recording (no camera in the simulator); a
  feed with posts, another person's entry and the profile peek, and
  joining, on the Duo. Apple's own Duo check was done by hand (its
  Xcode skill was not exported). Nothing more is planned for the Duo
  before launch unless one of these turns up a fault.
  *The short window also covers an iPad mini in landscape* (2026-12-06;
  simulator, iOS 27.2). Its window is 720 pt tall and the resting
  Timer's "+" was cut in half by the bottom edge, the same fault as on
  the Duo, one point outside the rule. The rule is now "under 740"; the
  whole resting page fits there, Save Thought included. The mini in
  portrait, and every other iPad and iPhone, are as they were.
- [x] **A + S — SDK baseline** (early, and its own change; 2026-11-20).
  From April 2027 an upload must be built with the iOS 27 SDK or later
  (App Store Connect warned at the build 1949 upload, built with the iOS
  26.5 SDK), and the iPad and Duo layouts should be judged on the SDK that
  ships. Move the project to a stable Xcode 27 release whose SDK covers
  the devices we must support. The Duo simulator came with 27.1, which is
  the only reason to prefer that version; 27.0 is installed as
  `Xcode-27.app` and its trial build was clean (2026-09-26, below). Full
  test run on both schemes; the deployment target stays iOS 26.4. One sync
  check, because C-174's trap is an assertion inside CloudKit: a fresh
  join on Sync Test installs (Device A and the iPad, trial container).
  The iPad survey and the manuscript spike do not wait for this.
  **Decided 2026-11-29: Xcode 27.2**, the latest release that day (Samuel
  installs it beside 26.6 and 27.0), so one move covers the baseline and
  the Duo simulator.
  **Trial on the installed Xcode 27.0, 2026-11-29**, with its own build
  products and nothing switched over. The app as it stood did not
  compile: 27.0 could not type-check the Timer page's `body`, to which
  the staging comparison (lengthened for sketches on 2026-11-22) had been
  added in two of its closures; the line it names is only where it gave
  up. That comparison is now one method, `reconcileWithStagingStore`,
  the same behaviour. After it: Debug and Release build; 1371 tests on
  the app scheme and 1607 on Sync Test on an iOS 27.0 simulator, the
  seven known order-dependent failures and no others; 126 distinct
  warnings in the app's sources.
  **Moved to Xcode 27.2 on 2026-11-29** (27B52, iOS 27.2 SDK). The
  install replaced Xcode 26.6: `/Applications/Xcode.app` is 27.2, 27.0
  stays as `Xcode-27.app`, and no 26.6 is left on this Mac (it can be
  downloaded again from Apple if ever needed). Nothing in the project
  names an Xcode version, so the move is the toolchain alone; the
  deployment target stays iOS 26.4. Debug and Release build with the
  same 126 distinct warnings in the app's sources; 1371 tests on the app
  scheme and 1607 on Sync Test on an iOS 27.2 simulator (iPhone 18 Pro),
  the seven known order-dependent failures and no others; a Release
  archive succeeds and is stamped Xcode 2720, `iphoneos27.2`, minimum
  26.4, device families 1 and 2 (a trial archive, deleted; nothing
  exported or uploaded). *Seen on the iOS 27.2 simulators, Debug, with a
  copy of the test journal:* on the iPad Pro 11-inch the Timer both ways
  up, the landscape arrangement with the metronome open, the Journal
  both ways up, an entry page, the entry editor, Profile, the score
  viewer and the Scores library panel; on the iPhone 18 Pro the Timer.
  All as on iOS 26.5 (the Journal and Profile compared side by side
  with the 26.6-built app on the 26.5 simulator). Two differences, both
  the system's: iPadOS 27 shows the app's name in the status bar, and
  Profile's cards are about 12 pt wider each side. *Not seen on 27.2:*
  the sketch pad, Insights, Comments and the other panels, Connected
  after sign-in, the 13-inch and mini sizes, any device. The 27.2
  install has the iPhone Duo simulator; the Duo item has not been
  started. **Left:** the sync check above (a fresh join on the Sync Test
  installs on Device A and the iPad), Samuel's look at a 27.2-built
  build on the iPad, then the Duo item.
  **The sync check found a crash before sync was reached (C-205).**
  Device A had no Sync Test install left, so 2049 went on as a new one
  (the iPad's went over 2027, its state file unchanged). On Device A it
  crashed when set-up finished and the Timer appeared: a stack overflow
  while the page was built. A device's main thread has 1 MB of stack.
  *Measured on the simulator only* (its stack is 8 MB, so nothing
  crashes there; the device's own use was not measured, only the crash
  and then its absence): the Timer, the entry editor and the review
  page each reached 780 to 880 KB in an unoptimised build, and the
  Timer 672 KB in Release. They now build their content in a body of
  its own (`ffbc4e6`): 432 to 496 KB unoptimised and 400 KB in Release,
  again on the simulator. `LargePageStackTests` shows that the wrapped
  content is a small value in its container, not how much stack a
  device has left. Sync Test 2050 (`ffbc4e6`) with the fix went on both
  devices.
  **Sync check run 2026-11-29 on Sync Test 2050 and passed.** *Device A*
  (iOS 26.6.1, a new install, on its own Apple Account, so it created
  that account's empty trial zone): set-up, the Timer and Profile opened
  without the crash (C-205 confirmed on a device), and sync was turned
  on at 18:42:44. First fetch, then the engine's own "account change:
  signIn" a second later and a send asked for while one was in flight,
  which is the sequence C-174 trapped on; the request was kept, 2
  records were sent, polls followed, no crash log. *iPad* (iPadOS
  27.0.1, installed over 2027): the engine was built from the saved
  state on the same zone with the journal intact (8 entries, 5
  attachments, nothing waiting); sync switched off and on again in
  Profile unlinked and re-enabled it with the state kept, and the engine
  was rebuilt; no crash log. Not exercised: a join that pulls a journal
  down, or media, on the new build; Device A is not on the trial
  account. Evidence in the shared notes,
  `local_0dcc80dc…/sdk-baseline-2026-11-29/`.
  **Codex reviewed `33a0ac2` and `ffbc4e6`, 2026-11-29: no blocking
  defects** (the staging method matches both call sites it replaced;
  the wrappers do not disturb state, focus, preferences, animation or
  geometry). No further full-suite run, stack audit or page refactoring
  without a concrete new failure.
  **The entry editor and the review page on Device A, 2026-11-29**
  (Sync Test 2050, unoptimised, iOS 26.6.1; a new install, so only
  disposable entries): a session added through the editor with a
  description and notes, saved at 19:46:52, and a timed session
  finished into the review page with notes, saved at 19:47:29. Both are
  in the store and both were sent; no crash log. With the Timer and
  Profile earlier, the three changed pages have now been opened on a
  device in the build that crashed before the fix. **Verified to this
  extent:** the move to Xcode 27.2, the two source changes it needed
  and the sync join, on the simulators and on these two devices.
  *The 13-inch and mini iPad, 2026-12-06* (simulators, iOS 27.2,
  Debug, a copy of the test journal): on the iPad Pro 13-inch the
  Timer both ways up, the landscape arrangement with the metronome
  open, the Journal and the entry editor; on the iPad mini the Timer
  both ways up (see the short window, in the Duo item), the Journal and
  the entry editor. All in their columns, nothing stretched or cut
  once the mini's landscape Timer was put right. Neither size has been
  seen on a real device.
  **Checked by Samuel on the iPad, TestFlight 2052, 2026-11-29** (the
  first optimised build on a device since the change; the iPad was in
  Solo, its test membership having lapsed): the entry editor, the
  review page, list editing and a tool panel all pass, and so does an
  audio take on the Timer held through a rotation, then kept and
  played.
  **Checked by Samuel on Device B, 2026-12-06** (iPhone 17 Pro, iOS
  27.2.1, Études from TestFlight, build 2052 as read from the device;
  disposable content): the Thought editor (a Thought has notes and a
  thread, not a title or description), the session review page, list
  editing and focus on the Timer, and a tool panel opened and closed.
  All pass.
  **Closed 2026-12-06.** The project builds, tests and ships from Xcode
  27.2 with the iOS 27.2 SDK; build 2052 is the first made that way and
  has passed on the iPad and Device B. The code review and these device
  checks stay closed. What the new SDK has not been seen on is recorded
  above and in the Duo item: a 13-inch or mini iPad and an iPhone Duo
  as real devices. C-204 and the Comments changes ride in 2052 and are
  tracked separately; the short-window Timer change is not in 2052 and
  goes out with the next planned build.
- [x] **A + S — iPad and the manuscript sketch at launch** (decided
  2026-11-20; replaces "iPad before launch: under consideration" of
  2026-10-16). Until 2026-11-20 the app target was iPhone-only in every
  configuration and an iPad ran it in compatibility mode. **State,
  2026-12-06:** every configuration is native on iPad, the pad and the
  page adaptations are built, and Internal Only builds 2034, 2038 and
  2052 have been on the iPad. Every page is signed off (2026-12-06).
  The original iPad work stays signed off. The new shared toolbar and
  score markup have their own item below and final QA in section D.
  **Scope, settled.** Preserve the existing appearance, navigation,
  controls and behaviour: the work is spacing, sizing and adapting the
  layout as sections open and close. Lists, attachments and the audio
  recorder keep their buttons (tap to open, tap again to close). Pages are
  adapted one at a time: agree the adaptations, implement, test the window
  sizes and open/closed states, Samuel signs off, then the next page.
  Every step keeps the iPhone experience unchanged. One app window. One
  manuscript page. No sidebar, no new selector or replacement navigation,
  no Journal list/detail redesign, no separate sketchbook, no ink revision
  or history system, no prerequisite controller refactor. Timer in
  landscape: the workspace direction is preferred, the arrangement worked
  out in the app. Size in points, not by device: the unfolded Duo is the
  wide case and the folded Duo the narrow one, so the Duo shares this
  work; ink works by finger (no Pencil on Duo). The Scores library and
  manuscript mock-ups (reviewed with Codex, 2026-10-16) are design
  references, not specifications. Additional manuscript pages are after
  launch (section E).
  **Order.**
  1. Native iPad in Debug only (`TARGETED_DEVICE_FAMILY` is per
     configuration; Release and Sync Test stay `1`), and a short survey of
     every page at full and narrow window sizes. **Done 2026-11-20**
     (`7b1e5fb`; the list is "Survey" below).
  2. The SDK baseline (previous item), separately. Steps 1 and 3 do not
     wait for it.
  3. Manuscript spike: a feasibility check, not an architecture project.
     **Done 2026-11-20: passed** (`ManuscriptSketchFile.swift`,
     `ManuscriptSketchFileTests`, 14; no screen uses it yet). The three
     proofs for the PDF that carries its own drawing (section A):
     (a) the drawing and paper come back after save and reopen, a byte
     copy (what sync or a restore delivers), the move into Documents and a
     replacement; the thumbnail path does not rewrite the file; to sync it
     is one file with one hash. (b) A failed or interrupted save keeps the
     previous sketch: the new file is written and read back, placed beside
     the old one, the record repointed and saved, and only then the old
     file removed (now `ManuscriptSketchEdits`; not `replaceAttachmentFile`). (c) The copy
     for another person is the pages drawn again with no metadata
     (`shareableURL`). The selected-pages export already drops the
     drawing, and a shared entry never uploads a PDF at all (it sends a
     picture of a page). The two routes that hand out the whole file,
     "Outside Études" and the Connected attachment send, both in the one
     share screen, now go through it (`urlForAnotherPerson`; ordinary
     PDFs and other files are passed as before). Sizes: 126 KB
     for 20 strokes, 229 KB for 200. Left for step 4, none a feasibility
     doubt: the pad itself and a Pencil on a device, recovery of
     unfinished work, and the clef glyph source (paths, or a bundled OFL
     font).
  4. Manuscript completed in the entry editor, alongside the Journal and
     editor iPad adaptations. **Built and signed off by Samuel
     (2026-12-06):** on the iPad, except the set-up page, which only a
     fresh install shows and which he signed off from the simulator.
     *The pad* (`ManuscriptPadView.swift`; layout approved by Samuel
     2026-11-20 with three refinements, all made): paper chooser, pen in
     three widths, eraser, undo and redo, two fingers to move and zoom,
     Save and a confirmed discard. The clefs are the system's own music
     symbols, sized and placed against printed music: the treble's loop
     circles the G line, the bass's dots sit either side of the F line, the
     alto spans the staff. The paper thumbnails show complete staves (one
     paired system for Piano). The tool in use carries a ring.
     *In the editor:* a fourth attachments button opens a new sketch,
     staged like an imported PDF. A sketch's tile offers "Edit sketch",
     which reopens it in the pad. A saved sketch is never overwritten: the
     edit is placed beside it, the entry's save repoints the record, and
     only then does the old file go; Cancel removes the new file instead
     (`ManuscriptSketchEdits`).
     *Unfinished work:* each sketch has its own copy on the device, written
     while the pad is open and kept after the pad's Save until the entry
     itself is saved (the finished sketch is only in the editor's memory
     until then; Codex's finding, corrected 2026-11-20). It goes when the
     entry's save is durable or the work is discarded (in the pad, by
     removing the tile, or by leaving the editor without saving), and is
     offered back otherwise (`ManuscriptSketchRecovery`; never synced or
     backed up, removed by Erase). Known leftover: if the app stops after
     an edit of a saved sketch is saved in the pad and before the entry is
     saved, the edit is recovered but the file placed before the stop
     stays in Documents, named by no record.
     *Checked:* on the iPad and iPhone simulators by finger, a new sketch,
     reopening and editing a saved one (the files and the saved record
     read on disk at each step), and recovery after the app was killed,
     for a saved sketch and for a new one, and after it was killed between
     the pad's Save and the entry's; `ManuscriptSketchFileTests` (27); the full unit run shows the seven known order-dependent
     failures and no other. **Not checked: a device, a Pencil, or writing a few bars to
     judge staff spacing and pen widths; the layout approval does not cover
     these.** On an iPhone the whole page shows at first and the staves are
     small until zoomed.
     *Review:* Codex's focused review (2026-11-20) found no blocker in the
     clean sharing routes or the save order, and the recovery gap above.
     The correction and one follow-up (the pad's Save requires its copy
     before the editor gets the sketch, `6244a6d`) were checked and the
     review closed the same day.
     *Device:* Études Dev build 1972 (`6244a6d`, Debug, no sync) installed
     on the iPad 2026-11-20 for Samuel's first session with a Pencil. It
     updated an old Études Dev (build 104, March 2026: a profile and five
     instruments, no entries; its store copied to the shared notes first).
     TestFlight 1949 and Sync Test 1948 untouched. The iPad was locked, so
     the first launch was not seen.
     *Device session, 2026-11-21* (Samuel, iPad with Pencil, Études Dev
     1972). Right as built: staff spacing at the size the page opens, the
     three clefs, palm rejection (no marks), erase, undo and redo, zoom
     and pan, a finger drawing as well as the Pencil, saving, recovery
     after closing the app mid-drawing, rotation, and landscape filling
     the width. **Failed: finding how to edit a saved sketch.** In the
     editor, tapping the thumbnail opens the viewer, as for every other
     attachment, and its pencil was Rename; the small "Edit sketch" under
     the tile was missed. **Settled by Samuel the same day:** in the
     editor, tapping a sketch's thumbnail opens it straight in the pad
     with its tools, as tapping any other thumbnail there edits that
     attachment; there is no separate edit button, under the tile or in
     the viewer. The sketch's title is set from a text button in the
     pad's top bar. Where a sketch is shown in the viewer, its Rename is
     that text symbol, not a pencil. He uses the finest pen most and the
     broad for filling note heads (the pens themselves were changed on
     2026-11-22; see "The Paper page and the pens", below). The star (the entry's
     picture) is on a sketch's thumbnail in the editor, as for a photo,
     and in the viewer where a sketch is only looked at; it is not in the
     pad (Samuel, 2026-11-21). **Printed bar lines** (same day): none, two
     or four bars to a row, switched from the pad's top bar at any time,
     since they are paper and not ink; even bars after the clef, a closing
     line at the end of each row, through both staves on piano paper;
     saved with the sketch. A sketch is edited only after Edit has been
     tapped for the whole entry; opening it from the entry page shows it,
     and that is settled (Samuel, 2026-11-21), not something to build.
     The clear bubble Samuel saw at the top right was the Pencil's own
     hover highlight, not a fault.
     Études Dev on the iPad updated with this (2026-11-21); the other two
     installs untouched.
     *iPad pages, begun 2026-11-21* (`WideWindowLayout.swift`; decided by
     the space a window has, never the device: a phone-sized space,
     portrait or landscape, is untouched).
     - *Journal:* in a wide, tall window the page is a centred column,
       720 pt at most, with the top buttons on the same column. **Signed
       off by Samuel on the iPad, 2026-11-21.**
     - *Entry editor:* opened as a sheet (a new entry), it is page-tall
       and column-wide, not the small panel that needed scrolling to
       reach Save; opened full screen (editing an entry), its content
       keeps to the column. Its wheel pickers (Start Time, Duration) get a
       panel that shows the whole wheel; its lists of choices (instrument,
       activity) get the whole panel. **Signed off 2026-11-21.**
     - *Save, in one place* (Samuel, 2026-11-21; iPhone as well as iPad):
       Save Session is at the top right, where Save Thought already was,
       in the entry editor and on the review page after a timed session.
       The button at the foot of those pages is gone. Always reachable,
       and with the keyboard up. **Signed off 2026-11-21.**
     - *The same two rules applied to six more pages* (2026-11-21): the
       review page after a timed session (page-tall, column-wide sheet;
       wheel pickers sized), the Scores library (the same sheet), and the
       entry page, Profile, set-up and Explore Connected (the column).
       About already kept to a column, and Insights already arranges
       itself. **Signed off by Samuel on the iPad, 2026-12-06.** Set-up
       is the exception: it needs a fresh install to appear, and Études
       on the iPad is not to be deleted for it (it holds his journal and
       its sync state), so he signed it off the same day from a fresh
       install on an 11-inch iPad simulator, portrait and landscape. It
       has not been seen on a real iPad.
     - *Explore Connected's example screens* are pictures of a phone, so
       in a wide, tall window they are held to about a phone's width.
       **Signed off 2026-11-21.**
     - *Timer, on trial* (Samuel, 2026-11-21: "be prepared to revert";
       begun in `772dd84`, shaped over his session on the iPad that day).
       At rest the whole group of buttons is centred on the page, both
       ways, in portrait and landscape. When a section is opened (the
       metronome or drone controls, the tuner, the audio recorder, the
       list, the attachments) the group keeps to the left and stays put,
       and the opened sections stack on the right, level with the first
       button, and scroll by themselves. This holds whichever way up, in
       any roomy window at least 800 pt wide; narrower keeps the single
       column. The list is treated as the session's page, not a tool: in
       landscape it is beside the buttons with the tools; in portrait it
       has its own area beneath both columns, centred, and scrolls there.
       On an iPad the list is a card like the tools; on a phone it stays
       flat. Attachments stay at the side, whichever way up. From the moment an audio take begins until it
       is kept or deleted, the page keeps its arrangement if the window
       changes shape, because moving the recorder would end the take.
       Also fixed from his session: the recorder's card stretching in a
       single column, and "+ Add line" with the keyboard up drawing a
       broken, flashing menu. The iPhone is unchanged. Landscape "feels
       great already" (Samuel). **Signed off on the iPad, portrait
       included, 2026-12-06:** no longer on trial.
     - Correction to the survey: the Duration wheels were not cut off at
       the top; nothing sits above the first value. The half-height panel
       crowded the wheel and cut its lower rows.
     - *The sketch on the Timer* (2026-11-21, `PracticeTimerView+Sketch.swift`):
       a fourth button beside audio, photo and video, on iPhone and iPad.
       It opens the pad without starting the timer. The sketch is a
       fourth staged kind and follows the existing hand-offs: Save
       Thought before Start, the review page after Finish. Its tile
       reopens the pad. Checked on both simulators. **Signed off by
       Samuel on the iPad, 2026-12-06.**
     - *The manuscript button's icon and the buttons' names* (2026-11-21):
       a stave and pencil drawn as a vector from Samuel's design
       (`ManuscriptIcon.swift`), on the timer and in the entry editor;
       and every icon button on the Timer named until first used
       (Session, Drone, Metronome, Tuner, Audio, Photo, Video, Manuscript,
       Attachments, List, Scores; none on the plus). iPhone as well as
       iPad. **Signed off by Samuel on the iPad, 2026-12-06.**
     - *The Paper page and the pens* (2026-11-21 and 22). Paper: six
       sheets in Samuel's order (No clef, Treble, Bass, Piano, Alto, Blank
       page), two across on a phone and three on an iPad; landscape fills
       the page, portrait has sheets of about the same size, spaced out.
       **Landscape "perfect" (Samuel); portrait built to his note.** Pens:
       the pad draws with PencilKit's even ink (`monoline`), not `pen`,
       whose three widths drew almost the same line and drew heavier with
       a finger than with the Pencil. Read back from his test page on the
       iPad (Études Dev 2014): the Pencil and a finger now draw the same
       lines, about 1.45, 2.25 and 3 pt. Existing sketches keep the ink
       they were drawn with. **Kept as they are (Samuel, 2026-11-22).**
     - *The page and the title* (Samuel, 2026-12-06). Twelve staves to a
       page, as on a printed A4 pad, where there were ten; six piano
       systems where there were five. The staff is the size he approved
       with the Pencil: the room comes from the top and bottom margins
       (25 mm to about 15.5) and a tenth of the space between staves
       (14.8 mm to 13.4). The side margins go from 17 mm to 10.5, so each
       staff is 7% wider, and no narrower than a printer can reach. The
       sketch's title is changed by tapping it; the separate text button
       is gone, and an unnamed sketch reads "Title", lighter, in the pad's
       bar (it is still listed as "Sketch" elsewhere). **Sketches drawn
       before this keep their ink where it was, so it no longer sits on
       the lines:** accepted by Samuel, nothing being released yet, and
       no paper version was added. **Decided again by Samuel,
       2026-12-06, with the outside beta in view: still none.** Only a
       handful of testers will sketch, all on this page from the start,
       and they know a beta may change or lose things. A change to the
       page after launch will need one. **Tried by Samuel on the iPad with the
       Pencil the same day (Études Dev 2072): "massive improvement", and
       the title "excellent".** One change asked for and made: in a
       space taller than it is wide the pad opens with the whole page in
       view (on an iPad in portrait it filled the width and left the
       last staff below the fold). In a space wider than it is tall it
       still fills the width, as he approved on 2026-11-21 and confirmed
       again on 2026-12-06. On the iPad's Études Dev as build 2073.
     - *Window controls* (2026-11-22): in a window that is not full
       screen the system's close and resize controls no longer cover the
       first button of a bar the app draws: the Timer and Journal (the
       profile picture), the attachment viewer (back), the manuscript pad
       (Cancel) and the video recorder (close). It is the system's own
       measure (`containerCornerInsets`, `containerCornerOffset`), zero in
       a full-screen window and on an iPhone. Seen on the iPad simulator
       in a resized window for the Timer, Journal, viewer and pad; the
       iPhone's Timer bar is pixel-identical. Pages with a system
       toolbar (entry page, Profile, editors) were already clear.
       **Confirmed by Samuel on the iPad, 2026-11-22** (Timer and
       Journal).
     - *Small sheets and viewers, surveyed 2026-11-22.* Nothing to
       change in the Thread picker, the Instruments and Activities
       managers, the Timer's instrument and activity pickers (a centred
       panel sized to its list), or the attachment viewer (a page fits
       and is centred, portrait and landscape). One fault fixed: in the
       Lists manager the instrument and activity pickers opened as a half
       sheet inside the panel; they now take the whole panel, as in the
       entry editor.
     - *Connected after sign-in, the feed included:* seen on the iPad
       on 2026-11-22 (step 7, "The signed-in Connected pages"). The feed
       is in the Journal's column, and the Connected entry page keeps the
       same column as the local one.
     - *The sketch on the review page* (2026-11-22,
       `PostRecordDetailsView+Sketch.swift`): a fourth button beside
       photo, file and score, on iPhone and iPad; a sketch's tile opens
       the pad, has the star and no page controls, as in the entry
       editor. The Timer holds every sketch, so one drawn or changed on
       the review page is staged on the Timer at the pad's Save: Back to
       Timer loses nothing, and it returns at the next Finish. Checked on
       the iPad simulator: new sketch, reopen and edit, Back to Timer
       (it is in the Timer's attachments with the edit), Finish, Save
       Session (three sketch files saved, nothing left staged, no
       recovery copy left). **Confirmed by Samuel on the iPad, 2026-11-22
       (Études Dev 2018).**
     - *Correction pass after the Codex review* (2026-11-22). Two
       findings fixed: an earlier staging write can no longer clear a
       sketch's newer recovery copy or replace a later saved version
       (C-200, Timer and review page), and a redrawn sketch of the same
       file length gets its new thumbnail (C-201). Added: **Show
       Manuscript** in Profile → Settings, with the Timer's other tool
       settings. On by default. Off hides only the manuscript button on
       the Timer and its first-use name; the row closes up around the
       other three. Sketches already on the Timer stay and open in the
       pad, and the entry editor and review page keep their manuscript
       button. Seen on the iPhone and iPad simulators.
     Codex closed the correction review at `dcb16ae`.
  5. Once the native shell and the sketch's save and re-edit path work:
     native iPad in Sync Test, with two device checks that are not left
     until every page is done. The install over a compatibility-mode
     install keeps the journal and the sync state; and a sketch made on
     one device arrives on the other and reopens as ink, its replacement
     after an edit arrives once with no duplicate, and when both devices
     edit it offline the later edit stands and the other is kept under
     Displaced by sync and restores as ink.
     **Run 2026-11-22 and passed** (`593b8eb`, Sync Test 2024; evidence,
     the two builds and the read-only reader scripts in the shared notes,
     `local_0dcc80dc…/step5-2026-11-22/`). Sync Test is native on iPad with
     one window, the same switch as Debug; Release is untouched. Devices:
     the iPad and Device A, both "Études Sync Test" on the trial container,
     zone `JournalC197`, sync on, as recorded on 2026-11-13; the builds were
     made with that zone on the command line. A baseline copy of each
     container was taken first. One disposable thought with one sketch.
     - *Upgrade in place.* On both devices the state file was byte for
       byte unchanged by the install; the iPad's first native launch built
       its engine from the saved state on the same zone, and both stores
       kept their 7 entries and 4 attachments. *Sync off stays off* was
       checked on the iPad simulator, not a device (both trial installs
       have sync on and were not to be changed): a compatibility-mode
       install with one sketch entry and sync off, upgraded in place, kept
       the entry and its ink, runs natively and still has no state file.
     - *Editable transfer.* Drawn on the iPad with the Pencil (treble,
       four bars to a row): 3 records and one 61,561-byte file sent; on
       Device A 7 seconds later, the same file by hash, the same four
       strokes, the same paper; it opened in the pad.
     - *Replacement.* Edited and renamed on Device A: the title as its own
       record with no file, then one 67,441-byte upload; the iPad replaced
       its file (8 strokes on both, same hash). One PDF attachment row and
       one sketch file on each device; the iPad uploaded nothing.
     - *Offline conflict.* iPad edit 10:44:49, Device A edit 10:46:18,
       both in Airplane Mode; Device A reconnected first. Both devices
       ended with Device A's later version (10 strokes, same hash). The
       iPad kept its own version as a file (14 strokes, paper intact) and
       listed one entry under Displaced by sync; it uploaded nothing.
     - *Restore* on the iPad put that file back (the same hash as the kept
       copy, 14 strokes), resolved the entry, sent it with one upload, and
       Device A took it. Restoring is a new edit: the version it replaced
       (Device A's) is then on neither device, as designed.
     - *Found and fixed:* after the conflict the iPad's Journal row and
       entry page showed an older thumbnail of the sketch (C-202). Two
       causes, `7e2f109` (the thumbnail cache went by path) and `8c63421`
       (the Journal row was not told its attachment had changed).
       **Confirmed by Samuel on the iPad, Sync Test 2027:** with the
       Journal on screen, and then the entry page, each of two further
       edits from Device A changed the thumbnail by itself.
     - *Left on the devices:* both run Sync Test 2027 on the same zone,
       holding the one test thought (one sketch, 20 strokes, the same
       file by hash on both). Études 1949 on both and Études Dev 2023 on
       the iPad were not touched.
     - *Not exercised:* a sketch sync-off upgrade on a physical device; a
       second iPad size; a conflict in which the iPad's edit is the later
       one; more than one sketch or page.
     *Paused here on 2026-11-22;* native iPad in Release and the
     Connected pages on iPad followed in step 7. Wider distribution is
     still a separate decision.
  6. Timer: consider the landscape arrangement early; build the sketch's
     place in it once persistence works, reusing the existing
     Thought/session hand-off (`TimerThoughtHandoff.swift`).
  7. The remaining pages; native iPad in Release when ready; then the
     release decisions (section A) and the final Internal Only TestFlight
     QA (section D).
     **Native iPad in Release: turned on 2026-11-22** (`af9e0ed`), the
     same one-window switch as Debug and Sync Test. Release's built
     Info.plist differs from before only in the device family, the one
     window and the icon name Xcode adds for iPad; its signed
     entitlements are identical. `SchemeConfigurationGuardTests` pins all
     three configurations. Native Release builds have since gone to
     TestFlight as Internal Only (2034, 2038, 2052) and onto the iPad and
     Device B; none has been distributed more widely. Supporting iPad
     cannot be withdrawn once a version is released with it.
     *The score viewer, 2026-11-22* (`2de9a6a`; iPad simulator). Opened
     from the Scores library it came up as a small centred panel: it was
     opened a fixed 0.15 s after the library sheet was told to close,
     while the sheet was still leaving. It opens when the sheet has gone
     and fills the window. Its top-left button clears the window
     controls. The Add Score choices open from the + button, not the top
     middle of the sheet. *The scanner* is the system's document camera
     and does not run on a simulator; seen on the iPad on 2026-11-22
     (below).
     *Seen and left as they are:* the erase sheet (a centred panel). In a
     window made full screen with the green window button, the system
     keeps the corner reserved and indents its own toolbar buttons; the
     app's bars match.
     *Connected, as far as it can be seen without an account* (iPad
     simulator, Debug's "Force Études Connected" switch, 2026-11-22): the
     Journal and Feed switch and an empty Feed, in the page's column; the
     People sheet, a centred panel; the entry page's like, comment and
     share row. **Not reachable without a signed-in member:** feed rows
     with content, another person's entry page, comments, the profile
     peek, sharing to a follower, and the membership screens after
     sign-in. A trial Release archive of `2de9a6a` exported for App Store
     Connect with the same signed entitlements as build 1949 (production
     push, Production CloudKit, same container and profile); it was not
     uploaded and was deleted.
     *The sign-in sheet* (Samuel, 2026-11-22): on an iPad it is a small
     panel, 440 by 340 pt at the default text size and taller with larger
     text, with room around the button; the sheet's content and the
     sign-in are unchanged, and a phone-sized space gets the system's own
     sheet as before.
     *The signed-in Connected pages: arrangement agreed 2026-11-22 and
     run that evening (below).* The iPad stays on Samuel's main Apple Account and joins as
     his own Connected account; Device A, on his other Apple ID, is a
     separate account that he follows from the iPad. No sample screen is
     built. Read from the devices and the code first:
     - *The iPad's local profile is published on entering Connected,
       whether or not sync is on* (`publishLocalProfileSnapshotToDirectoryIfPossible`).
       It holds "Samuel Dixon", "London", and eight instruments all
       marked visible (Bass Guitar, Double Bass, Guitar, Horses, Mandolin,
       Op-1, Piano, Tuba). The preparation is to make the visible
       instruments match his real profile before joining.
     - *Its journal is the 18 October copy:* 118 entries, 86 marked
       shared. Nothing is published at sign-in (posts are queued only when
       an editor saves), so they are not re-sent; an entry saved on the
       iPad while signed in would publish its old content.
     - *Device A.* Études there holds the same copy and belongs to his
       main identity, and a sign-in by another identity is refused while
       that journal is on the device (C-114). So Études on Device A must
       be deleted and installed fresh; that removes its local copy and
       sync state and nothing else. Études Sync Test there is bound to the
       main account: on another account it refuses to sync and keeps its
       journal and state.
     - *Age.* On 16 October, with Device A on its own Apple Account, the
       sandbox age fixtures were ignored and Apple returned a cached
       answer (C-113). On 11 and 13 November, with Device A on the main
       account, a development-signed build and a fresh Sandbox Apple
       Account, the fixture was honoured after Revoke App Consent. The
       proposed set-up (the other Apple ID again) has not been tried
       since October, so the answer there is not known until it is tried.
       The iPad's install already holds Apple's confirmed answer.
     *Sequence approved by Samuel, 2026-11-22, with these rules:* the
     existing beta tester's account is the second member if it can be,
     and then Device A is left alone (Samuel asks them; nobody is
     contacted on his behalf). On the iPad he hides, not removes, the
     instruments that are not on his profile, and because sync is on
     those are changes to his shared profile, not temporary settings.
     Editing and sharing checks on the iPad use newly made disposable
     entries; the historical shared entries are left untouched. If Device
     A is used, its signed-in identity is verified in the running app
     after the reinstall, not from its files alone; and if the adult
     check refuses it, that route stops there.
     *Internal Only build 2034, 2026-11-22* (uploaded by Samuel, Internal
     Only, and installed on the iPad from TestFlight over 1949 with its
     journal and sync state intact): archive
     `Etudes 2034 (7b7f2eb)` in `~/Library/Developer/Xcode/Archives/2026-11-22/`,
     from a clean tree. Bundle `com.sdsongs.etudes`, version 1.0, build
     2034, iPhone and iPad, one window, no StoreKit file. Its App Store
     export (a check only, not uploaded) is signed Apple Distribution
     with entitlements identical to build 1949's: production push,
     Production CloudKit, the same container. Built with Xcode 26.6 and
     the iOS 26.5 SDK, so the SDK baseline is still outstanding. Unit
     tests at `7b7f2eb`: 1355 on MOTIVO and 1591 on MOTIVO SyncTest, the
     seven known order-dependent failures and no others.
     *The signed-in Connected pages, run 2026-11-22.* The iPad on
     TestFlight 2034 joined as Samuel's own account (a Sandbox purchase).
     Device A, on his other Apple ID, had Études deleted and a
     development-signed Release (2035) installed fresh, and joined as a
     new disposable account, "Device A Test"; the adult check passed
     there through the Sandbox account's age setting. Each follows the
     other. **Seen on the iPad, portrait and landscape, and right as they
     are:** the feed with both accounts' posts, another person's entry
     page, comments (with the keyboard up, and with comments in the
     list), People, the share destination sheet, Profile's Connected and
     Account sections, the scanner (the system's camera) and the scanned
     score opened across the window. **Fixed:** the membership choices
     ran edge to edge and now sit in the column (seen on TestFlight 2052,
     2026-12-06; below); and C-203,
     found here and not an iPad matter: a saved PDF shared from the
     entry's editor was refused. Neither fix is in build 2034.
     **Decided by Samuel and built the same evening** (iPad simulator,
     both ways up; passed on the iPad with build 2038, below): *the
     profile peek* was a small
     card low in a tall, mostly empty panel; its sheet is now a small
     panel fitted to the card, 440 pt wide with the same margin all
     round, growing with larger text and a longer list of instruments.
     *Comments in landscape:* after a comment was sent, the field stayed
     in the middle of the panel with a blank below it until the iPad was
     turned. The keyboard had gone but the space it took was still
     reserved (seen only on the device; the simulator does not do it).
     In an iPad's panel Comments now keeps clear of the keyboard by the
     keyboard's own reports, and reserves nothing from the moment it
     starts to leave: the field is at the foot of the panel, above the
     keyboard while it is up, with the comments scrolling above it. The
     panel itself is unchanged, and so is everything on a phone. Unit
     tests after both: 1363 on MOTIVO, the seven known failures and no
     others. **Seen and Apple's:** the membership cards showed dollar
     prices while Apple's purchase sheet showed pounds; the cards print
     StoreKit's own price text unchanged. To look at again in the final
     TestFlight QA. **Not layout:** Samuel's directory row held no
     picture, so his avatar did not show to followers; he saved it again
     on the iPad and it now shows on Device A. The server holds two
     posts for his account (the iPad's 86 shared marks are the October
     copy's, not posts). **Left as it is until Samuel
     chooses:** the disposable account exists on production; Device A is
     on the other Apple ID. *Device A's installs, 2026-12-06:* TestFlight
     had put build 2052 back over the development-signed Release, and on
     it the adult check refused the test account again (C-113; captured
     in a sysdiagnose that day). A development-signed Release from the
     tip (2065, `7411340`) was installed over it at Samuel's word for the
     C-204 and Comments checks, its 3 entries, 5 attachments and its
     sign-in unchanged. Études Sync Test 2050 is also on it. TestFlight's
     automatic updates will replace the development build again unless
     they are switched off there.
     *The two Connected checks, 2026-12-06* (iPad on TestFlight 2052,
     Device A on development build 2065, both rejoined). **Comments:
     passed** on the iPad: one's own post with no commenters shows "No
     comments yet" in place of the field. **C-204: failed.** A new
     sketch shared from the iPad reached Device A, but the edited sketch
     showed there only after Études was force quit. The fix in 2052 goes
     by the post's `updated_at`, which nothing ever moved after the post
     was created (the server showed the picture uploaded again and the
     post's time unchanged). Corrected the same day: the publisher now
     writes `updated_at` with the attachment references. Not in 2052.
     **The corrected fix passed the same evening**, the roles swapped
     because the publisher is the side that changed: Device A
     (development build 2067, `b1e72ac`) shared a new sketch and then
     redrew it, and the iPad (TestFlight 2052, which already has the
     follower's half) showed the new drawing after a feed refresh
     without being quit. The server shows that post's `updated_at`
     moving with the second upload. The publisher's half goes out with
     the next planned build; until then a post edited from a TestFlight
     2052 device still shows its old picture to followers until they
     restart.
     *Internal Only build 2038, 2026-11-29* (uploaded by Samuel, Internal
     Only, and installed on the iPad from TestFlight over 2034; read
     before and after, the journal, its files, the sync state and the
     Connected sign-in are unchanged, and the first launch caught up with
     nothing to fetch; the device checks are below): archive
     `Etudes 2038 (f478853)` in `~/Library/Developer/Xcode/Archives/2026-11-29/`,
     from a clean tree, for the four things above that build 2034 lacks
     (the fitted profile panel, Comments in landscape, the membership
     choices in the column, C-203). Bundle `com.sdsongs.etudes`, version
     1.0, build 2038, iPhone and iPad, one window, no StoreKit file. Its
     App Store export (a check only, not uploaded, deleted afterwards) is
     signed Apple Distribution with entitlements identical to 2034's.
     Xcode 26.6 and the iOS 26.5 SDK, as before. Unit tests at `f478853`:
     1363 on MOTIVO and 1599 on MOTIVO SyncTest, the seven known
     order-dependent failures and no others.
     *Checked by Samuel on the iPad, TestFlight 2038, 2026-11-29.*
     Device A had to be brought back first: its test membership had
     lapsed, a lapsed member's posts leave followers' feeds, and on
     TestFlight 2038 the adult check refused it (C-113, the stale answer
     from Apple, six weeks on). A development-signed Release (2041) was
     installed over it with its data kept, and it rejoined through the
     Sandbox age setting. **Passed:** Comments in landscape (a comment
     sent on a Device A Test post; the keyboard goes and the field is
     not left mid-panel); the profile peek, a small fitted panel both
     ways up (the margin above and below the card is about 26 pt against
     16 pt at the sides; left as it is); C-203 (a saved sketch made
     shareable in an edit: no card, and it reached Device A). **The
     membership choices in the column: passed** later the same day, on
     TestFlight 2052 once the iPad's cancelled test membership had
     lapsed (Samuel's screenshots, portrait and landscape: both choices,
     Continue and Restore Purchases in a centred column 688 pt wide,
     the same width both ways up). The prices read $4.99 and $49.99,
     Apple's own text for that Apple Account, still to be looked at in
     final QA; no introductory offer is shown, as expected for an
     account that has already used it. **Found:** C-204, an edited shared attachment kept
     its old picture on the follower's device until Études was
     restarted; fixed in the app, not in 2038. Also noticed, both older
     than this build: on your own post with no commenters the comment
     field took text but Send was off, and a comment the server refused
     failed without a word. Both changed in the app the same day at
     Samuel's word, not in 2038: the author sees "No comments yet" in
     place of the field until someone comments, and a failed send shows
     "Couldn't Post. Please try again." with the text kept
     (`CommentComposerTests`). The note was seen on the iPad simulator;
     the failed-send message has not been seen on a device.
     *Internal Only build 2052, 2026-11-29, the first on Xcode 27.2*
     (uploaded by Samuel, Internal Only, and installed on the iPad from
     TestFlight over 2038; read before and after, the journal's 119
     entries and 89 attachments, its 96 files, the sync state and the
     Connected sign-in are unchanged, and the first launch built its
     engine from the saved state with nothing to fetch; his device
     checks are still to come): archive
     `Etudes 2052 (f6785e9)` in `~/Library/Developer/Xcode/Archives/2026-11-29/`,
     from a clean tree. Over 2038 it carries C-204, the two Comments
     changes, the Timer's compile fix and C-205 (the large pages' stack).
     Bundle `com.sdsongs.etudes`, version 1.0, build 2052, iPhone and
     iPad, minimum iOS 26.4, no StoreKit file; built with Xcode 27.2 and
     the iOS 27.2 SDK. Its App Store export (a check only, deleted
     afterwards) is signed Apple Distribution with entitlements identical
     to 2038's. Unit tests at `f6785e9` on an iOS 27.2 simulator: 1373 on
     MOTIVO and 1609 on MOTIVO SyncTest, the seven known order-dependent
     failures and no others.
     *Build 2076, 2026-12-06, for the outside test group* (uploaded and
     released to the group by Samuel the same day; a couple of downloads
     by the evening. It carries C-206, which needs sync on across two
     devices). Samuel wants the existing outside TestFlight group,
     not updated since before the Internal Only builds, brought up to
     date with the iPad, the sketch pad and sync. The earlier builds
     were uploaded as Internal Only and cannot be offered to that group,
     so this one is for an ordinary upload. Archive
     `Etudes 2076 (effee26)` in `~/Library/Developer/Xcode/Archives/2026-12-06/`,
     from a clean tree. Over 2052 it carries the short-window Timer
     (iPhone Duo, an iPad mini in landscape), the twelve-stave page, the
     tapped title and the opening zoom, and both halves of the C-204
     correction, the edit time now to the millisecond (`effee26`, after
     Codex's check of `b1e72ac`). Bundle `com.sdsongs.etudes`, version
     1.0, build 2076, iPhone and iPad, minimum iOS 26.4, no StoreKit
     file, Xcode 27.2. Its ordinary App Store export (a check only,
     deleted afterwards) is signed Apple Distribution with entitlements
     identical to 2052's. Unit tests at `effee26`: 1382 on MOTIVO and
     1618 on MOTIVO SyncTest, the seven known order-dependent failures
     and no others. Its release ended "Internal Only"; `CLAUDE.md` and
     `AGENTS.md` were corrected the same evening. Sync
     stays off by default. The group's last build was 1784 (`8d958f8`,
     2026-10-11): data model V10, before the adult-only gate and before
     C-114's fix. The only model change since is V11, and a V10 journal
     upgraded straight to it is what the upgrade trial of 2026-11-04
     tested; Device B's Études has also come from 1802 (the same week)
     to 2052 with Samuel's own account and journal. A 1784 install
     itself has not been upgraded to 2076. Still to do on this build: one edited-sketch sharing
     check between the two accounts (Codex, for `effee26`).
     *Candidate 2087, 2026-12-06* (`1064c52`, not uploaded): 2076 plus
     the first part of C-206's correction. Archive `Etudes 2087 (1064c52)`
     in `~/Library/Developer/Xcode/Archives/2026-12-06/`, from a clean
     tree; same identity as 2076; ordinary App Store export (a check,
     deleted) signed Apple Distribution with entitlements identical to
     2076's. Unit tests 1382 on MOTIVO and 1620 on MOTIVO SyncTest, the
     seven known order-dependent failures and no others. Meant for
     Samuel's own devices first, to see the loop end on Device B; the
     build for the group follows the second part and Codex's review.
     *Candidate 2089, 2026-12-06* (`3aba387`, not uploaded): both parts
     of C-206's correction. Archive `Etudes 2089 (3aba387)` in the same
     folder, from a clean tree, same identity and entitlements. Unit
     tests on that code: 1382 and 1627, the seven known failures only.
     Superseded by 2091: Codex's review found C-207 in it.
     *Candidate 2091, 2026-12-07* (`d0c1bbc`, not uploaded): both parts
     of C-206's correction, reviewed by Codex (one round, 2026-12-07; no
     finding in the part that deletes in iCloud), and the correction of
     its one finding, C-207. Archive `Etudes 2091 (d0c1bbc)` in
     `~/Library/Developer/Xcode/Archives/2026-12-07/`, from a clean tree,
     same identity and entitlements as 2076. Unit tests on that code:
     1382 and 1629, the seven known failures only. C-206 and C-207 have
     not been seen on a device. Superseded by 2093: Codex's check of
     the correction found C-208 in it.
     *Build 2093, 2026-12-07* (`e36e573`, **uploaded by Samuel
     2026-12-07** for the outside group, after Codex checked and approved
     the correction of C-208): 2091 plus that correction. Archive `Etudes 2093 (e36e573)` in the same
     folder, from a clean tree, same identity and entitlements as 2076.
     Unit tests on that code: 1382 and 1631, the seven known failures
     only. **Seen on Device B 2026-12-07** (Études, TestFlight 2093,
     read over the cable): the repeated downloads have stopped (C-206,
     first part). The second part, and C-207 and C-208, have not been
     seen on a device. The nine orphaned records, with their details
     records, were removed from Samuel's zone by hand on 2026-12-07 on
     his word (the zone then held 113 entries and 81 attachments,
     Device B's exactly). Device B applied the 18 deletions at 09:46
     and holds nothing for them any more; its journal is unchanged (113
     entries, 81 attachments). The iPad was not read.
     *The SDK baseline* (the item above) was outstanding for everything
     up to build 2038, which was built and judged with Xcode 26.6 and the
     iOS 26.5 SDK. From 2052 the build is on the SDK that will ship; what
     is left is Samuel's look at the iPad pages on such a build, and the
     iPhone Duo check.
  **Survey, 2026-11-20** (Debug, iPad Pro 11-inch simulator, iOS 26.5:
  full window in portrait, 834 pt wide, and landscape, 1210 pt; a narrow
  window, about 375 pt). Nothing crashes or is unreachable. **The narrow
  window is the iPhone layout, unchanged.** Three things recur at full
  size:
  - *Width.* Every page stretches to the window's edges.
  - *Sheets.* iPad shows a sheet as a small centred panel, about 580 by
    650 pt, whatever it holds.
  - *Window controls.* In a resized window the system's close and resize
    controls sit on top of the top-left button (the profile picture on
    Timer and Journal).

  Page by page:
  - *Set-up:* the fields and Continue run edge to edge.
  - *Timer:* the column of buttons stays centred and reads well. The
    instrument and activity names, "+ Add session" and "+ Add thought",
    and the list row ("+ Add line", "Save list", "+ Import list") are
    pinned to the far edges, away from the buttons they belong to. An
    opened section is a full-width card: the metronome's controls stretch
    with it (touch and hold), the drone's stay small and centred (touch
    and hold), the tuner's scale spans the whole width, the audio recorder
    likewise. In landscape one open section pushes the capture, lists and
    scores buttons off the bottom; two (drone and metronome) push Start
    Timer down as well. This is the case for the landscape arrangement.
  - *Entry editor (Add Session):* in the small panel; Save Session is
    reached only by scrolling. The Duration picker opens as a half-height
    sheet inside the panel and its wheels are cut off.
  - *Scores library:* in the same small panel.
  - *Journal:* cards run the full width; in landscape a line is 1200 pt
    long.
  - *Entry page:* correct, sparse, full width.
  - *Insights:* already arranges its cards in three columns. Least work.
  - *Profile:* correct; rows run the full width with the control at the
    far right.
  - *Explore Connected:* the photograph and the example screens scale up
    with the width and look oversized.
  - *Not seen:* camera, video and trim (no camera in the simulator); the
    attachment and score viewers; the Thought editor; Instruments,
    Activities and Lists; About; Connected after sign-in (feed, comments,
    people, joining), which needs Release; the sync screens, which Debug
    never shows; the 13-inch size; Pencil.
  **Manuscript scope** (idea 2026-10-11; scope agreed 2026-10-16). Digital
  manuscript paper with freehand drawing, finger or Pencil; no
  recognition, engraving, playback or symbol editing. Paper, chosen before
  drawing: single staff with printed treble, bass, alto or no clef; piano
  (paired staves, clefs and braces printed); plain. Printed clefs are part
  of the paper, not a symbol palette. Controls: pen with a few
  thicknesses, eraser, undo/redo, zoom/pan, save/discard, recovery of
  unfinished work. Fixed page size and staff positions; screen size and
  orientation change the view, never the staves. A sketch button on the
  timer page opens the pad without starting the timer; a sketch is a
  **fourth staged kind** (`StagingStore` knows audio, video and image) in
  the existing hand-off: Save Thought before the timer starts, absorbed
  into the session if the timer is started, a normal session attachment
  during a session. Saved Thoughts are never absorbed by a later Start
  (true today; pin with a test). Output is a PDF (`AttachmentKind.pdf`
  already flows through editor, viewer, journal rows, sharing and sync)
  that carries its own editable `PKDrawing` and paper settings as
  document metadata (decided 2026-11-20, section A), so there is no
  separate drawing file; reopening and editing regenerates the PDF and
  thumbnail. "Edit sketch" is offered only for a PDF that carries a
  drawing. Anything that leaves for another person is a clean copy
  without the drawing; exchanging editable sketches is out of scope.
  **Design consideration, not an approved layout (2026-10-11):** when
  manuscript capture arrives, reassess PTV's capture controls together
  rather than adding another row. Consider a stave/pen or treble-clef
  launch icon, clearly distinct from the musical-note session-setup
  control, and direct access to written thoughts alongside audio, video
  and manuscript.
  **Checks.** Regression checks are chosen by the behaviour changed;
  touching the project file or a sync screen does not by itself call for a
  sync trial. Sync implementation is closed after build 1949 (section E):
  no new audit and no repeated full trial without a concrete new defect
  that this work causes or exposes. The Profile and set-up changes made
  after 1949 (the confirmation and Cancel when sync is turned on, the
  set-up action moved to the foot, the shortened copy) get a short device
  check at the next Profile or set-up checkpoint, not at final QA. iPad
  work does not make sync public: it stays off by default and Internal
  Only, and public availability is a separate decision (section A).
  **Estimate, reassessed 2026-11-21.** The 2026-10-16 figures (9.5–13.5
  agent-weeks for iPad with markup and manuscript; about 7–10 without
  markup) were far too high for the building. Steps 1, 3 and most of 4,
  eight page adaptations and the Timer arrangement took two working
  days. Those figures assumed a larger scope (sidebar, sketchbook,
  history) and a scope document and several review rounds per step. What
  is left to build (the sketch on the Timer and the review page, the
  remaining pages, native iPad in Sync Test and Release) is days of the
  same kind. What does not shrink is everything that is not building:
  Samuel's sign-off of each page on the device, the two-device sketch
  checks in step 5, the SDK baseline and iPhone Duo check, and the final
  TestFlight QA. Unknown at that date and seen since: Connected after
  sign-in on an iPad (2026-11-22), a sketch arriving on a second device
  (step 5), and the 13-inch and mini sizes (simulators only,
  2026-12-06).
- [x] **A + S — iOS 27 compatibility check** (iOS 27 public 2026-09-26).
  S: update one test device to iOS 27 and run the practice tools, a
  recording, playback, and a Connected purchase and sign-in on the current
  TestFlight build. A: trial build with Xcode 27 (Debug, Release, Archive,
  unit tests) without switching the project over. **A done 2026-09-26, clean:**
  Xcode 27.0 (needs macOS 26.6) builds Debug and Release with no new warnings
  (42 vs 44 on 26.6); the Archive succeeds and is correctly stamped; unit tests
  on the iOS 27.0 simulator: 1,090 passed, 0 failed, 49 skipped (46 need the
  local Supabase stack, 3 are timing-dependent by design). **S partly done
  2026-09-26:** on Device B, iOS 27: all recorders, practice tools, playback,
  and Connected sign-in and purchase work. **Complete.** Needs Xcode 27 installed
  alongside Xcode 26.6 as `Xcode-27.app`, not over it. Keep shipping
  TestFlight builds with Xcode 26.6 until the trial is clean. Minimum stays
  iOS 26.4.

- [x] **A + S — Blocking follows the account (B-51).** Approved by Samuel
  2026-12-13 for building, local rehearsal and one Codex round, and then
  for production: **applied 2026-12-13.** A block now
  belongs to the Connected account: one server call records it and
  removes both follows, a new request or private reply across it is
  refused, and the member's other devices pick it up at sign-in, on
  coming forward, and when People or the Blocked list opens. A block
  sent later than it was made cannot undo an unblock recorded since
  (C-227), and queued work is only ever carried out as the account that
  made it (C-228; both found by Codex, fixed 2026-12-13). A list from
  before this build belongs to no account: it keeps hiding those people
  on that device, and the Blocked list asks once whether to add it to the
  Connected account it names. Block and unblock stay outside the
  membership gate (Samuel: expiry must not remove a safety control). Before the server change
  the app blocked exactly as before (it removed the follows itself and
  held the block until the server could take it), which is how build 2137
  was device-tested first. **A done:** migration, apply and
  rollback scripts (`supabase/sql/2026-12-13-b51-*`); rehearsal
  `supabase/tests/b51/rehearse.sh`, 85 pass over PostgREST with real
  member sessions; unit tests and the app's own calls against the local
  stack; production's attachment policy and the three functions read
  (read only) and match what was rehearsed. **Limits to keep in the
  wording:** blocking stops access to shared posts, new requests, private
  replies and sends. It does not hide the member from search, and it does
  not remove what the other person already received. **Rollback is a degraded state, not full
  protection:** it keeps the blocks, their travel between devices and the
  removal of follows, but the server stops refusing new requests and
  private replies across a block (the app still hides them, so a request
  cannot be approved by accident). It is for one case only, one of the
  three functions failing for members; the way back is
  `…-reenforce-production.sql`, which also removes follows that appeared
  meanwhile. **Deployment, 2026-12-13:** Codex's focused look at
  C-227/C-228 was complete; the read-only preflight
  (`…-preflight-production.sql`) matched every guard; the apply script ran
  once, final row `applied | 0 | 2 | 3`; `supabase/tests/b51/
  verify-production.sh` then passed 41 of 41 through PostgREST with three
  disposable members' own sessions (block recorded and both follows gone;
  new requests and private replies refused both ways; reply-to-all leaves
  the blocked member out; an unrelated member unaffected; unblock restores
  no follow and a new request waits for approval), removed them, and left
  the counts where they started; `supabase/schema/` was refreshed and its
  diff is B-51's objects only. Rollback was not used. The two-device check in
  section D passed the same day. **Left:** the policy line ("Accounts you
  block") is approved and in the final text (`docs/legal/`); live at
  `etudes.app/privacy` since 2026-12-13.
- [ ] **A + S — Pre-release correctness pass** (2026-12-12; C-210 to
  C-219 in `docs/audit-findings.md`, one commit each). **A done:** the
  Timer keeps the picked instrument and list on return (C-210); streaks
  use the device's calendar (C-211); "<1m", singulars and one-day
  ranges (C-212); the privacy manifest declares file timestamps and
  uptime (C-213); the standard price says it renews and how to cancel
  (C-214); deleting a Journal entry asks first, no full swipe (C-215);
  an unkept take is kept when the recorder closes (C-216); the editor's
  Cancel asks before discarding (C-217); a join whose account sign-in
  failed offers sign-in again (C-218); VoiceOver labels, permission
  prompts and "this device" (C-219).
  **Follow-up, 2026-12-13, after Codex's one round** (no finding on
  C-215; one on C-218): purchase preparation shows busy, runs once,
  stops when the paywall is left and binds the token to the account
  that fetched it (C-218); an untouched duration picker keeps the
  seconds (C-221); Journal rows use the device's date format (C-222);
  filter labels pass contrast (C-223); the test identity leak is fixed
  (C-220); the manifest lists collected data and the label mapping is
  reconciled (C-224); `ITSAppUsesNonExemptEncryption = NO` with its
  basis (C-225); the factory-reset tests skip off the simulator
  (C-226). Unit tests, last run 2026-12-13 with the B-51 work and its
  fixes in and the local Supabase stack up: 1,460 run, 6 skipped (3
  timing-dependent by design, 3 that only run inside their own isolated
  rehearsal), none failed, in one serial run. Without the stack the
  local-stack classes skip instead. Debug and Release build; a Release
  archive of the same source carries the eleven
  collected data types, the encryption declaration and the
  prompts. Seen in the iPhone simulator (Debug): C-210's instrument,
  C-212, C-215's alert, C-216, C-217, C-221, C-223. Not seen on screen
  anywhere yet: the paywall (C-214, C-218), the sync wording (Debug
  never syncs), C-222 in another region. **S: the device checks are one
  row in section D; the ASC and publication steps are in section C.**

- [x] **The home page as a notebook, and Save… (approved 2026-12-13,
  local; three commits).** Samuel: timing should be one thing the page
  offers, not the thing it asks for, and untimed work should be saveable
  as a session.
  (1) **Save…** sits above captured material. It opens
  the existing editor through the existing hand-off as a Thought, with a
  Thought / Session choice; Session shows the instrument, activity and
  description carried from the home page, and a duration that starts as
  "Add duration" (never inferred), with Save Session unavailable until
  one is set. Switching keeps everything entered; Cancel asks if anything
  changed, the type included, and leaves the material on the home page.
  Save… starts private as either type. Holding Save… and choosing Log
  session opens the same draft as a Session, also private. Switching
  retains the person's sharing choice. Log a past session without material uses
  the usual preference (`UntimedSave.swift`, `UntimedSaveTests`).
  (2) **Show Tool Labels** (Profile → Settings, on by default) controls
  Home tool names and the labels beside People and Insights in Journal
  and Feed. Off keeps the icons in place and the unread count visible.
  (3) **Arrangement** (entry actions updated 2026-12-15).
  Timer, Audio, Photo and Video sit above Manuscript, List and Scores.
  Add a thought (light bulb) and Log a past session (clock with the
  Manuscript pencil) each sit on a centred row below those tools, with
  the same button size and 12 pt spacing. Show Tool Labels controls both
  captions. Each button opens its editor directly.
  Only Add a thought puts Notes first and focuses it, with Thread and
  Time below.
  With untimed material, Save… and Attachments replace both entry buttons
  without moving the tools above. The Timer tool
  starts the timer and turns solid green; the time and Pause / Finish /
  Reset open beneath its row as before, and while timing the tool only
  brings them into view. Entry actions stay hidden while running or paused.
  With something captured, Attachments then has the bottom row alone.
  **The timer panel** (Samuel's mock-up): the time and its three controls
  sit in one pale sage panel; the numerals are dark green and show from
  00:00; the buttons have pastel fills with dark text (each over 6:1,
  `TimerPanelStyleTests`): Pause blue-grey, Resume sage, Finish a soft
  red, Reset a soft orange (Samuel, after trying build 2134), and only
  the Pause/Resume button cross-fades; the Timer tool is grey like the
  other tools until it is first tapped. **Thread chip:** a thread chosen
  on the home page now shows a tick and a stronger outline (a single
  chip gave no sign it had been set); not seen on screen by the agent,
  as the simulator journal has no recurring thread; the Timer tool is solid green
  only while running and pale green while paused. The note button is "Details". The tool rows stop growing at the
  largest ordinary text size, because at the accessibility sizes the
  fourth tool left the screen (`HomeToolArrangementTests`). About's two
  sentences are reworded.
  Verified: the full unit suite on the finished code, 1,481 run, 51
  skipped (the local-stack classes, with no stack running), none failed;
  Debug and Release build. Seen in the simulator (Debug): iPhone 18 Pro
  idle, material waiting, timing, Timer tapped while timing, Reset
  keeping a sketch, Finish through its review to a saved session, labels off, every text size up to the largest
  accessibility one, and the whole Save… flow to a saved 2-minute session;
  iPad Pro 11-inch portrait and landscape with Attachments and List open
  beside the column and the timer running; iPad mini in both
  orientations. Not seen: the sharing row (the simulator journal is Solo,
  so the four sharing rules rest on unit tests), Stage Manager windows narrower than the mini, and any
  physical device. **S: device acceptance is a row in section D; two
  picture jobs are in section C.**

### Score markup and the shared drawing toolbar

**A + S · launch item 1a · decided 2026-12-21.** Allow roughly 9–14
agent-days for the remaining work including Sketch and automated QA,
plus Samuel's device checks and TestFlight turnaround. This replaces
October's estimate of 2.5–3.5 agent-weeks.

- [x] **Interaction spike.** Samuel approved the feel with Apple Pencil
  on **iPad, Études Dev 2237**. The simulator checks covered finger input,
  reload, cropped and rotated pages, flattened output and canvas release
  across 48 pages. Ink disappears on close. The direct PencilKit PDF
  draw call crashed on the 26.4 simulator. Rendering only the ink as an
  image over the original page passed the alignment checks.
- [x] **1. Realign Études Dev.** Device B and iPad received the same
  signed Debug app in place, **2242 (`bdd914b`)**. Both installed
  versions verified. This combines the temporary markup trial and
  Home audio icon (C-308) with the iPhone-only Apple Music experiment
  (C-309). On both devices check the stamp in Profile, Audio and
  Scores → Try markup on a sample score. The iPad uses Files for audio.
- [x] **2. Share the drawing toolbar.** Sketch and Markup use the same
  controls for undo/redo, three pen widths, yellow highlighter, stroke
  eraser and iPad finger input. Sketch keeps its medium default, finger
  input, title, paper, bars, Save/Cancel and recovery. A saved sketch
  reopened with its old strokes and new highlight. The shared PDF kept
  the highlight and contained no editable drawing.
- [x] **3. Accept the Scores reader and Sketch on devices.** Samuel
  approved the shared toolbar on **Device B and iPad, Études Dev
  2244 (`2d928a4`)** on 2026-12-21. This build clears ink on close.
  Keep the disposable sample's Reload and Preview until save and share
  replace them.
- [x] **4a. Make ink durable locally in Études Dev.** Library scores
  autosave each edited page by score UUID, original PDF hash and page
  number. Page exit, Done, close and backgrounding flush changes. The
  sample stays temporary. On iPhone and iPad simulators a highlight
  survived termination during Markup, remained editable and stayed
  erased after another relaunch. The PDF bytes were unchanged. Tests
  cover interrupted writes, retry, damaged ink (C-312), renaming,
  replacement, a moved library, backup eligibility and both removal
  paths with and without journal references (C-138).
- [x] **4b. Device B, Études Dev 2246 (`0379498`).** Samuel confirmed
  that marks on an existing library score survived relaunch. Separate
  marks on multiple pages, quitting without tapping Done, erasing the
  last stroke and renaming the score all passed. In 2246, saved
  session attachments showed only the original PDF.
- [x] **4c. iPad, Études Dev 2246 (`0379498`).** Samuel passed the
  Apple Pencil persistence checks. He also scanned a PDF score into
  the library, marked it up and confirmed the marks survived app restarts.
  The real Apple backup and restore check on **Device A, Études
  (TestFlight)** remains in section D once the feature reaches Release.
- [x] **4d. Show the current marks in the owner's Journal (Études Dev).**
  Existing and new sessions keep their page selections and read the
  latest marks and erasures from the same score. **Edit in Scores**
  opens the original page in the full score. Done returns to the same
  excerpt. Removing a referenced score leaves it readable with its
  marks. The Feed and Journal shares keep the original PDF. The iPhone and
  iPad simulator checks used pages 1 and 3 and edited page 3 from the
  second page of the excerpt.
- [x] **4e. Check Journal links before ink sync.** Samuel reported all
  green on **Device B and iPad, Études Dev 2249 (`3aef74b`)**. He
  described editing with Apple Pencil on iPad as “incredibly natural”.
  Both simulators also confirmed that editing page 3 from the Journal
  left the timer's active score on page 2.
- [x] **5. Prove private iCloud sync for markings.** Études Sync Test
  uses the existing Scores sync and one private record per changed
  page. An erased page sends an empty drawing. Only competing edits
  use the clock. Other versions keeps the displaced drawing, or the
  PDF and editable marks if another device deletes a score with unsent
  work (C-316, C-317).
  Two local test libraries passed page-before-PDF delivery, offline
  edits, sync off/on, older records, failed writes and Restore.
  Samuel confirmed on **Device B and iPad, Études Sync Test 2251
  (`4488083`)** that marks synced both ways and survived relaunch.
  Offline edits on different pages, erasing the last mark while the
  other device was offline, same-page conflicts and Restore, and
  receiving edits with Markup open in Scores all passed.
  Samuel confirmed the Journal checks on **Device B and iPad, Études
  Sync Test 2252 (`a49cd33`)**. The session created on Device B showed
  pages 2 and 3 on iPad with aligned marks and thumbnails. **Edit in
  Scores** and simultaneous edits with the Journal editor open passed.
  The iPad used Trial Owner A for one launch. Both saved owners stayed
  unchanged. Clock skew and remote deletion recovery were tested on
  simulators.
  Keep the original sync trial closed. Complete section C before
  enabling ink sync in Release.
- [x] **6a. Share from Scores in Études Dev and Études Sync Test.**
  Choose the whole score, current page or selected pages. **Original**
  is the default each time. **Annotated** flattens just those pages
  into a new PDF for Person, Ensemble and Outside Études. No editable
  ink leaves with the PDF. Journal and Feed sharing stay unchanged.
  On the simulators a 69.6 MB annotated excerpt kept its pages and
  marks through **Share via…**. Fine lines and highlights were visible
  in a second PDF reader.
- [ ] **6b. Check shared copies on devices.** On Device B and iPad
  in **Études Dev 2259 (`c3888da`)**, compare Original and Annotated
  on disposable scores, including a rotated scan. Check the received
  pages, fine ink and highlights in print. Confirm later edits leave
  the sent copy unchanged. On Device B in Études Dev, check Person
  and Ensemble with agreed Connected test recipients.

One drawing per page. No layers, history, session versions, recognition,
stamps, separate annotation manager, library redesign or new practice flow.

### Apple Music player (C-309, C-310)

**A + S · iPhone, Études Dev only.** Launch timing is undecided.
Samuel tested Catalogue and My Library playback, slower speeds and
A–B looping on Device B, including the streaming fix in 2244. He
approved the artwork layout in Études Dev 2246 (`0379498`).

- [x] **Precision.** Samuel approved Catalogue and My Library on
  **Device B, Études Dev 2253 (`3a1b0fc`)**. The merged player includes
  one-finger scrolling, automatic fit on setting B, manual zoom,
  adjustable markers, loop suspension and the revised speed control.
  It stays out of Sync Test and Release.
- [ ] **iPad.** Adapt the artwork, time bar and speed wheel for both
  orientations. Test Catalogue and My Library on iPad, Études Dev.
- [ ] **Private song references.** Let musicians attach an Apple Music
  song to a Session or Thought. Show artwork, title, artist and a discreet
  Apple Music label. Tap to reopen the recording in the Études player.
  Store no audio. Keep the attachment private by default, even when the
  musician shares the entry. Choosing **Attach** only adds it to the Journal.
- [ ] **Optional Connected reference (proposal).** When publishing a
  Session or Thought, offer **Include Apple Music reference** only for
  songs with a public catalogue link. Leave it off for each new post.
  **Listen on Apple Music** opens the link using the listener's own
  access. Never upload audio, personal library IDs, A–B points, saved
  passages or practice settings to Connected. Start with a link and the
  musician's own words. Hold automatic title, artist and cover thumbnail
  display pending Apple's guidance below.
- [ ] **Music Used.** At Finish, follow **Scores Used** and offer
  **Attach** or **Don’t attach** once per song. Try 30 seconds of
  cumulative playback while the timer is running, excluding pauses and
  browsing. Also suggest a shorter passage if the musician deliberately
  sets and plays an A–B loop.
- [ ] **Returning to a song.** Each entry keeps a reference to the
  recording. Like marks on a score, the latest A–B points apply across
  entries until cleared. Reopen from any entry, Catalogue or My Library
  with the same points, paused at 1× with looping suspended. No separate
  save step, speed recall or session-by-session copies of the points.
- [ ] **Recently practised.** Show songs beneath the empty Apple Music
  search field, most recently practised first. Tap to return to the player.
  Keep the two existing choices, Catalogue and My Library.
  Use the existing **Threads** on Sessions and Thoughts to organise the
  work. No third tab, separate “Working On” library or Apple Music playlist.
- [ ] **Optional idea for later.** Explore **Save passage** for keeping
  several passages per recording. Names are optional. Recall, adjust or
  delete a passage, with only one active at a time. Ordinary A–B recall
  should work without ever saving a named passage.
- [ ] **Song identity and private iCloud sync.** Match the exact recording
  across Catalogue and My Library. Check references, loop edits and Clear
  across the owner's devices with optional sync. Keep the Journal record
  if a song disappears. Never silently substitute another performance.
  Test songs removed and added again, library tracks without a
  catalogue link and songs that become unavailable.
- [ ] **Smaller iPhones.** Check long titles, A/B and Clear touch
  areas and the landscape speed wheel on a compact iPhone, Études Dev.
- [ ] **Before enabling Release.** Review Apple's MusicKit terms for
  playback and sharing. Check the production App ID, permission wording,
  privacy disclosures and messages for denied access, missing subscriptions
  and connectivity problems. Replace developer diagnostics with guidance
  for musicians.

**Questions for Apple · open.** Consider an [App Review appointment](https://developer.apple.com/help/app-review/before-submitting-for-review/app-review-appointment/)
to discuss [guideline 4.5.2](https://developer.apple.com/app-store/review/guidelines/)
and [the MusicKit terms, §3.3.6(D)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/).

1. Can a paid practice journal include optional MusicKit playback for
   existing Apple Music subscribers at no extra charge, with no Connected
   membership required?
2. May musicians change speed and repeat a passage they choose using
   MusicKit's playback controls, with no extraction, editing or export
   of audio? Are any additional permissions needed?
3. May a musician explicitly share a public song link with followers in
   the subscription-only Connected feed? Does that subscription affect
   the answer if playback opens in Apple Music using the listener's account?
4. Does a **Listen on Apple Music** link qualify as playback-related use
   of MusicKit's song title, artist and cover thumbnail, or would the card
   need in-app playback? May we store just the public link and load those
   details on the listener's device? What attribution, privacy disclosures
   or separate permissions from rights holders would be needed?

### Connected video copy and sharing privacy (C-75, C-319, C-320)

**A + S · launch item 1b · decided 2026-12-26.** Samuel brought C-75
forward after measuring his own recordings on Device B.

- **Connected video** (Feed, Person, Ensemble) always goes as a prepared
  copy: 1080p HEVC at about 5 Mbps, SDR, at most 30 fps, sound kept.
  Choosing to share is the consent.
- **60 seconds encouraged, 75 seconds maximum, 50 MiB** checked on the
  finished file and kept whatever the Supabase plan.
- **Outside Études** stays full length, at original quality where safe.
- **Nothing shared carries** location, device, lens or date, or picture
  or sound from outside what the file plays. Photos are written again
  with only the picture and its orientation, which loses the HDR boost.
- Never shortened, left out or degraded automatically. The original is
  never the fallback. Journal originals, recording quality, import and
  iCloud sync are unchanged.
- Wording: "Share a highlight", a minute or less, and **Share Outside
  Études** in place of "Share via…".

- [x] **0. Device measurements.** Device B, Video Spike (a separate test
  app that reads no Études data), 2026-12-26. Apple's preset with a size
  target held 4.5 to 5.1 Mbps, about eight times real time at 1080p and
  2.5 times for 4K HDR. An 83 s recording made 51.9 MB. Samuel approved
  the bass, 4K 60 fps HDR, portrait, slow-motion, muted and clap clips
  and both cleaned photos. A copy interrupted by leaving the app fails
  with no output and works when repeated.
- [x] **1. Share-copy core.** `VideoShareCopy.makeConnectedCopy`, used by
  nothing yet. It checks the finished copy and deletes it on any failure.
  The sound is always decoded over exactly what plays and encoded again
  at 256 kbps (Samuel, 2026-12-27), so it keeps its full length and
  nothing stored in the source is copied across (C-319). An interruption
  is temporary; everything else is permanent. Device B ran this code on
  42 clips and trims (2026-12-27) while it still copied untouched sound.
  `VideoShareCopyTests` use generated clips only.
- [x] **2. Feed publish uses it.** Built and passed on Device B
  2026-12-27. At Save a shared video is judged by its length, read from
  the file's header, not by the original's size. The upload makes the
  copy and sends it as `.mp4`; the original is never sent. A copy refused
  for good stops the entry through the C-242 notice, with wording for too
  long, too large, no storage and could not be prepared, and is not made
  again until the next launch. An interrupted copy keeps the entry queued
  and is made again on the next pass. The sheet reads "Share a
  highlight" for a long video, with Trim first, and "Share via…" is now
  "Share Outside Études". **Device B, Études Dev 2261, viewed from
  Device A:** a 4K clip and a trimmed, rotated clip played correctly
  from the Feed; a recording over 1:15 raised the sheet, and Trim and
  Share Outside Études worked once C-324 was fixed; leaving the app
  after Save & Share gave no notice and one post. The stored copy was
  an `.mp4` of 65 s and 42 MB with picture and sound only and no
  location or device details. Publishing asks for no background time
  and shows no progress, by decision (Samuel, 2026-12-27).
- [x] **3. Person and Ensemble sends use it.** Built and passed on
  Device B 2026-12-27 for a Person; **the Ensemble send is still to be
  checked on a device**, once a test account follows two people.
  Before anyone is picked a video is judged by its
  length, not the original's size, and one over 1:15 raises the same
  "Share a highlight" sheet with Trim and Share Outside Études. At Send
  the copy is made, uploaded as `.mp4` and removed; a failed upload
  makes it again on the next Send. A copy that cannot be made stops the
  send with its reason and the original is never sent
  (`ConnectedVideoSend`, `ConnectedVideoSendTests`). An unnamed video
  shows the member's title or its automatic date title on the sender's
  screens; the recipient gets the member's title or "Video", never the
  date or the file's id (Samuel, 2026-12-27). **Device B, Études Dev
  2262, received on Device A:** a 4K clip arrived and saved to Photos
  with no location or camera details; one over 1:15 raised the sheet,
  and Trim and sending the trimmed copy worked once C-325 was fixed;
  leaving the app during Send gave the message and one delivery. Two
  sends took one to two minutes because iOS used mobile data (the copy
  took 7 seconds each time); accepted, no change.
- [x] **4. Trimmer** opens at 60 seconds from the oversized sheet and
  shows the 75-second maximum. Built 2026-12-27 and passed on Device B
  2027-01-01 (Études Dev 2264) on both routes. A video trimmed in order to share (from the Feed sheet
  or a send to a person) opens with its first minute selected and says
  "Connected videos can be up to 1:15. Only the trimmed copy will be
  shared." Over that, Length turns orange,
  the line says to shorten it, and Save Trimmed Copy waits. Recordings
  and ordinary Journal trims are unchanged (`TrimShareLength`,
  `MediaTrimTests`). The first Feed check found C-328 (about half of
  all trimmed videos were refused by the share copy); fixed the same
  day, after which the refused post uploaded and a Person send arrived.
- [x] **5. Photos** cleaned on Connected and Outside Études shares.
  Built 2027-01-01 (`PhotoShareCopy`): a shared photo is the picture
  written again with its orientation and nothing else, on the Feed, to
  a Person or Ensemble and Outside Études. One that cannot be copied,
  or whose copy is over 50 MiB, is not shared: on the Feed the entry
  stops with the existing notice and Share Without It. Passed on
  Device B 2027-01-01 (Études Dev 2265): Feed, Person and Outside
  Études, with the Feed's uploaded copies read back from the server.
  The over-the-limit and damaged-photo notices rest on the tests.
- [x] **6. Outside Études video.** Built 2027-01-01
  (`VideoOutsideCopy.swift`); passed on Device B the same day (Études
  Dev 2266). A video leaves
  for another app as a copy with no location, device or date, full
  length. The picture's own frames are copied across when none is
  stored outside what plays, so frame size, rate and HDR are kept;
  otherwise it is encoded again at the source's frame size, aiming at
  the source's file size. The sound is always encoded again from
  exactly what plays (256 kbps): an untouched recording's sound cannot
  be told from a cut's, by the file's figures or by decoding it. So a
  second, switched-off soundtrack (Spatial Audio) does not travel
  (accepted by Samuel, 2027-01-01). The temporary `ShareVia-…` and
  `share-…` folders are cleared at launch, and those over an hour old
  when another video copy is made. Checked on the device: a full-length
  performance, a trim, a muted video, Cancel and retry, leaving the app
  mid-copy, the too-large sheet, and the journal unchanged. HDR was not
  exercised: the Photos picker had already made the 4K 60 Dolby Vision
  test clip 4K 30 H.264 on import.
- [x] **7. Lossless audio: Save as New only** (C-321). Built
  2027-01-01 and passed on Device B the same day (Études Dev 2267): for
  a PCM, Apple Lossless or FLAC recording the trimmer offers only Save
  as new. Checked with an imported WAV; an Études recording still
  offers Replace.
- [x] **A recording's automatic date title is not sent as its name**
  (C-326). Built 2027-01-01 and passed on Device B the same day (Études
  Dev 2267): a Timer recording the member never renamed leaves as
  "Recording" to the Feed, to a Person or Ensemble and as an Outside
  Études file name. Decided at sharing time; the journal's titles and
  file names are unchanged. The server held "Recording" for the post
  and both sends, and "Bass Exercise_1" for the named trim.
- [ ] **Review and acceptance.** One Codex round. Then Device B, Device A
  and iPad with: the imported 4K clip, an ordinary trim, a rotated trim,
  portrait and landscape Camera clips, 4K 60 fps HDR, slow motion, a
  muted clip, an uncompressed soundtrack, a clap for sync, a recording of
  75 to 80 seconds, leaving the app mid-copy and an offline retry.
  Samuel's own test files stay out of the repository and off Supabase.
- [ ] **Remove Video Spike from Device B** with Samuel's agreement once
  acceptance is done.

After launch: skip unchanged attachments when only the text of a shared
entry is edited (C-322). Not doing: a custom encoder, a kept copy of the
share file, rotation without re-encoding in the trimmer, the Photos
picker's encoding preference, the trimmer's passthrough check, audio
posts being encoded twice.

## C. Configuration (Samuel, in App Store Connect / Supabase / web)

- [ ] **A + S — Score ink schema (item 1a).** The checker now expects
  `ScoreInk` (file, fileHash, userModifiedAt) and `AttachmentMeta.scoreID`.
  Samuel verified editable marks and Journal links with a disposable
  score in the development container on Device B and iPad through
  Études Sync Test 2252. Deploy the additive schema and check a fresh
  Production export with
  `docs/sync-trial/check_schema.py` before enabling ink in Release.
  Études Dev cannot test iCloud sync.

- [ ] **Private sync on the shipping configuration**
  (`docs/sync-trial/production-configuration.md`). Done 2026-11-10: the App
  ID's iCloud/CloudKit (only the new container `iCloud.com.sdsongs.etudes`)
  and Push capabilities; the CloudKit schema exported from the trial
  container, corrected (three fields, C-184) and deployed to Production.
  The Release preflight passed and build 1908 (`9dd52ff`) went to
  TestFlight as Internal Only on 2026-11-10 (section D's checkpoint).
  Was left, and superseded 2026-12-06 (below): **remove the test journal
  from Samuel's own iCloud** (the Production private database of his main
  Apple Account holds the fixture journal, and the Development one the
  preflight's) before he turns sync on for real. The app's
  own "Remove Études Data from This Device" is **not** a route for this:
  it keeps the iCloud copy by design (C-181), as do turning sync off and
  deleting the app. The targets, the two routes that do delete the zone
  and the safeguards are proposed in `personal-icloud-cleanup-proposal.md`
  (session notes folder, beside the checkpoint script); nothing has been
  cleaned up. The reviews are closed and the implementation phase with
  them (2026-11-20, record under "Sync" in section E); widening
  distribution beyond Internal Only is a separate decision of Samuel's,
  not taken.
  **Samuel's own journal moves to Études by sync, not by cleanup**
  (decided 2026-12-06, so that he uses the shipping app with his real
  history). The Production copy is no longer to be removed: it becomes
  his journal. Compared 2026-12-06 with Études Dev on Device B (build
  1812, data model V10, local test mode; 113 entries, 81 attachments):
  the copy the iPad syncs holds 111 of the 113, two of them with test
  edits in the notes, all 81 attachments (17 gained their typed title),
  and 10 test entries with 9 attachments. Missing are two text-only
  entries (19 October, 2 December). His account's shared marks are local
  only (3 posts on the server, all test entries on the iPad); Samuel:
  leave the marks. Done by Samuel 2026-12-06, about 22:00: he deleted
  the six test entries in Études (TestFlight 2052) on Device B and turned
  sync on in that install as it stood (not through a reinstall, which I
  had suggested to keep its test profile out). Read over the cable
  minutes later: 112 entries (the 111 plus "New jam ideas", 11 October),
  nine test entries deleted, 98 media files still waiting for Wi-Fi; the
  profile reads Samuel Dixon, London, Bass Guitar on the device and in
  the Connected directory; one profile merge is listed under Displaced by
  sync; the install's extra instrument "Bass" joined his profile's
  instruments, and its picture was published as the avatar at 22:02. To
  do by hand: the two missing entries, the notes edits, the picture and
  "Bass" if unwanted. Compared at 22:25 with the Études Dev copy
  (`compare_containers.py`, receiver): 113 entries and 81 attachments on
  both sides, every attachment file and all seven scores identical in
  content. What differs: the two entries Samuel re-made by hand (new
  ids, small differences in title, effort and sharing); the profile
  picture is not Études Dev's; four hearts on entries did not come
  across (the October copy was loaded without them); this install's
  location setting reads Hatfield under one scope and London under the
  other; two test Lists remain. The Lists contexts are all there under
  this install's instrument ids. One finding from the run: C-206. A full copy of Études Dev
  taken read-only on 2026-12-06 (120 files, verified) is the reference
  for the comparison afterwards and the fallback; it also upgraded
  cleanly to V11 in a Release build on a simulator (`compare_containers.py`,
  0 failures). Études Dev is not touched. Still in iCloud and harmless
  to shipped builds: the Development environment's copy.

- [x] Founding 500 introductory offer: free first year on both products, no end
  date (seen in ASC 2026-09-21). Remove manually at ~500.
- [ ] **App price £4.99** in App Store Connect (Pricing and Availability),
  set before submission. Check the Paid Apps agreement, tax and banking are
  active.
- [ ] **Promo codes** for beta testers, teachers and a few reviewers at
  launch (check ASC for current limits).
- [ ] **Re-read the terms, privacy policy, App Store description and
  `etudes.app` for "Solo is free"** wording now that the app is paid. (The
  app's own copy only says "free" about the Connected trial; checked
  2026-10-09.)
- [ ] Production App Store Server Notifications URL. Keep Sandbox as it is.
- [ ] Production Billing Grace (C-31).
- [x] Privacy policy published at `etudes.app/privacy`, **live
  2026-12-13** (`docs/legal/privacy-policy.md`: iCloud sync, account-wide
  blocking, "Solo" removed, dated 13 December 2026). Samuel uploaded
  `etudes-web-v8`; the live page was fetched the same day and is byte for
  byte the approved build, as is `/terms`. `privacy.html` redirects to
  `/privacy`. The live `robots.txt` carries Cloudflare's own managed block
  in front of ours; that is Cloudflare's setting, not the upload. Earlier
  notes, kept for the reasoning: drafted 2026-09-23
  (Desktop). Its backup line ("up to 7 days") is true on Free and Pro. Before
  publishing: approve the age row (replaced 2026-10-15 for the built gate;
  see `docs/app-store-privacy-disclosures.md` §8), add
  the date, then publish. The internal legitimate-interests assessment (LIA)
  for the safety, age-check and support uses was drafted 2026-09-23 (Desktop).
  Approve it alongside the policy.
- [ ] **Supabase: Free through beta, Pro at launch** (decided 2026-09-23). Free
  has no backups, 1 GB file storage, 5 GB/month downloads, and pauses after a
  week of inactivity, so open the app now and then during beta. Upgrade to Pro
  (about $25/month, daily backups kept 7 days, **spend cap on**; B-46) on
  launch day. Keep the cap on until real usage and paying members justify
  turning it off.
  **At the upgrade, set Storage's project-wide upload limit to at least
  52,428,800 bytes** (B-45). Supabase applies it on top of the bucket limit,
  and Free can't go above 50 MB, which may be less than the app's 50 MiB. If
  it's lower, some files the app allows would fail to publish.
- [x] `etudes.app/terms` published, **live 2026-12-13**
  (`docs/legal/terms-of-use.md`), in the same `etudes-web-v8` upload as the
  policy and verified with it. Holding your terms including the safety
  section. The app links to it, and to `/privacy`. Full Terms of Use drafted
  2026-09-23 (Desktop), including the safety section and relying on Apple's
  standard EULA for the app licence. Holding pages live at both addresses
  (checked 2026-09-23); replace them with the final text before App Review.
- [ ] **Launch-day privacy policy check:** re-read it against the launch
  build. Finalise the provisional age row for the adult-only gate, set the
  "Last updated" date, and confirm nothing else has changed. The Supabase
  upgrade to Pro needs no change (backups are worded "up to 7 days").
- [x] ASC privacy labels **published 2026-12-13** by Samuel, after the
  policy went live: eleven types, each App Functionality, linked to the
  user, no tracking. Mapping in `docs/app-store-privacy-disclosures.md`.
- [x] Privacy Policy URL (`https://etudes.app/privacy`) entered in App Store
  Connect, 2026-09-23 (holding page for now).
- [ ] Support URL in App Store Connect, and a Terms of Use link in the app
  description.
- [ ] Age rating set to match the legal decision.
- [ ] Supabase Data Processing Agreement accepted.
- [ ] **ICO data protection fee:** SD Songs Limited, Tier 1, £52/year. No
  exemption covers running Connected, and beta test accounts already count,
  so pay now. Check the ICO register first in case the company is already
  listed.
- [ ] App Review notes. Explain follow approval (strangers can't see content),
  how to reach Connected, and the report/block locations.
  Drafts in `docs/app-review-access.md` (2026-12-13).
- [ ] **Reviewer access through the adult gate: awaiting App Review.**
  Samuel sent the enquiry 2026-12-13, case ID 103042082241 (text in
  `docs/app-review-access.md`). No reviewer exception, bypass or demo
  mode is built, and none will be without Samuel's approval and Apple's
  agreement. Bring Apple's reply back first.
- [ ] **Privacy label and manifest (C-224):** **Customer Support**
  (emailed reports) and **Other Data Types** (the adult flag) were added
  in App Store Connect and the label published 2026-12-13; it lists the
  same eleven types as the manifest. Left: Xcode's privacy report from an
  upload archive (Organizer → Generate Privacy Report; steps in
  `docs/app-store-privacy-disclosures.md` section 9), not known to have
  been generated.
- [ ] **About Études and Explore Connected** (built 2026-12-19).
  On Device B and iPad, both in Études (TestFlight), check the guides
  from Profile against the final interface. Check that the illustrations
  stay in place when tapped and the score has a clear edge. Only the
  privacy example should open. Try the star and eye, then check the iPad
  layout in a narrow window. The example only changes sample data.
- [ ] **Listing screenshots.** Open the [agreed interactive mockup](docs/app-store/Etudes-App-Store.html)
  or the [index of iPhone and iPad artwork and copy](docs/app-store/README.md).
  Retake any images that show the home page from the accepted build
  on iPhone and iPad. Simulator drafts of the
  new home page, idle and timing, are in `docs/listing-screenshots/`
  (iPhone 18 Pro, 1206 × 2622, throwaway content; not for upload as
  they are, and the 6.9-inch size is not among them). The video recorder
  image on the “Everything to hand” card is a temporary composite.
  Replace it before upload with a real screenshot from the accepted
  build, with the controls clear of the player's hands.
  Nothing is published without Samuel.
- [ ] **Listing wording.** The [agreed UK description](docs/app-store/copy/description-iphone.txt)
  includes the optional iCloud sync wording and the founding members offer.
  Confirm the offer is still available before submission. Check the
  [iCloud sync wording](docs/sync-trial/policy-drafts-icloud-sync.md)
  with Samuel before entry. The policy and terms were published
  2026-12-13 (`docs/legal/`).
- [x] **Export compliance (C-225):** the build declares no non-exempt
  encryption. US classification, read against the current provisions:
  at most mass-market software, 5D992.c under 15 CFR 740.17(b)(1); no
  classification request and no yearly self-classification report
  (740.17(e)(3) covers components, not a complete retail app). Basis and
  the one open point (5D992.c or EAR99, which does not change reporting)
  are in the register row. Nothing filed.

## D. Final QA — TestFlight build, one run

Name the device **and** install for each step. Use a fresh Sandbox tester for
the join.

- [ ] Clean first join with the Founding 500 offer: Sign in with Apple → trial
  purchase → Connected works on the first attempt.
- [ ] Share a session, see it from the other device; unshare, and it disappears.
- [ ] Report, block, and the word filter.
- [ ] Account deletion (lapsed and active).
- [ ] Erase All on a disposable install (never Device B).
- [ ] Backup and restore on Device A, Études (TestFlight), disposable
  journal only. Journal, Scores and media survive, with ink still editable.
- [ ] Smoke test: recording, tuner, metronome, Lists, playback speed.
- [ ] iPad (native TestFlight build): the rows above that differ by
  device (join and purchase, recorders, the smoke test at a narrow
  window), and a manuscript sketch by Pencil and by finger.
- [ ] **Score markup and Sketch (item 1a).** Before the final run, on
  iPad and Device B in Études Dev, use new test documents for Pencil and
  finger checks, including palm rejection, zoom, page turns and window
  resizing. On the submission build, Device A in Études (TestFlight),
  mark a throwaway score, relaunch, edit and compare Original and
  Annotated for current, selected and all pages. Confirm Sketch still
  saves and reopens. On iPad and Device B in Études (TestFlight) inspect
  the controls and reading view only. Keep personal journals untouched.
- [ ] **Lists on Home (C-296).** On Device A and iPad, both in Études
  (TestFlight), add a heading and several items without dismissing the
  keyboard. Let an item wrap, then edit an earlier line. The cursor should
  stay visible without manual scrolling. On the last line, check that
  Add line stays in reach when there is room. Try both iPad orientations.
- [ ] Correctness pass (C-210 to C-226), on Device A (Release) unless
  said; nothing here on Device B or the iPad's own journal except
  reading. Timer: pick the second instrument, add a list line,
  background and return: both kept. Record a take, stop, open the
  tuner: the take is under Attachments. Journal: swipe a throwaway
  entry: a button only, then an alert naming it; delete a shared one and
  it leaves Connected. Editor: type a note, Cancel: it asks. Paywall,
  fresh Sandbox tester: the offer state and the standard-price state
  both show renewal and cancellation lines; aeroplane mode straight
  after the Apple sheet, Subscribe: "Sign-in didn’t finish", Sign In
  Again works once back online. A fresh install: the camera and
  microphone prompts read correctly. VoiceOver: the Timer's Insights
  button, Share with followers, Favourites. iPad (TestFlight build,
  reading only): "this device" in Leave Connected.
  Follow-up (C-218, C-221 to C-223, sync wording). Paywall, signed out
  of Connected: tap Continue, go straight back before sign-in ends, wait
  a minute: no Apple purchase sheet appears; Continue shows busy and a
  second tap does nothing. A session under a minute: open Duration, tap
  Done: still "<1m". Thought rows and a followed person's post show
  dates in the device's format (try 12-hour time in Settings). Filter
  card labels readable, also with Increase Contrast on. Profile reads
  "iCloud sync" (no "trial"), says it is not part of Connected, and
  still asks before turning on; About has the matching line.
  Blocking (B-51 client, before the server change): on Device A, with a
  test account pair, block someone who follows you: no "Block Not
  Finished" alert, they leave Followers, and they are listed under
  People → Blocked; Unblock removes them from the list. If the Blocked
  list shows "… blocked on this device earlier. Add to the Connected
  account …?", the name is that test account's; "Keep on This Device"
  leaves the list as it is and the question does not return.
  **Deletes: only entries made for the test and named so ("DELETE
  TEST …"), whether or not sync is on. The build stays internal-only
  until this row is done.**
- [x] Blocking by account across two devices, after B-51 (2026-12-13,
  Samuel, build 2137 from TestFlight). Arrangement agreed first: his own
  Connected account on Device B and the iPad, blocking only the "Device A
  Test" account; nobody signed out, nothing in the journal involved.
  Blocked on Device B: no alert, listed under Blocked. The iPad, brought
  forward: listed under Blocked there, gone from Followers and Following.
  Unblocked on the iPad; Device B, brought forward, no longer listed it.
  The server agreed at each point (counts only): one active block and no
  follows after the block; no active block after the unblock. Two
  removed records are kept, as designed: this unblock, and the mirror
  one from Device A's test earlier that day, which that device sent once
  the server could hold it. The two accounts then re-followed each other. The refusal of
  new requests and private replies across a block was shown on the
  server with disposable members (`verify-production.sh`), not on a
  device.
- [ ] Home page and Save (after the next internal build), **Device A
  (TestFlight), throwaway entries only**: the rows of tools and their
  names, Add a thought ready to type in one tap, Log a past session with
  the keyboard down and **Save** beside **Attachments** above a waiting sketch.
  Check that these two buttons replace the lightbulb at the same height.
  Starting the timer and fading the hold hint should keep the timer row still.
  In a new Thought, check that the last line stays above the keyboard
  through 50 lines and editing an earlier line keeps that line in view.
  Check the timer panel running and paused (nothing moves between them,
  00:00 shows at once). Check Show Tool Labels off and on. Timer starts,
  turns green and a second tap shows the controls. Check Pause, Finish
  and Reset. Record or sketch without the timer → Save → New entry → Thought, then
  again as Session ("Add duration", Save Session grey until set). Cancel
  after a change asks, and the material stays on the home page. Hold
  Save and choose Log session to open the same material as a Session.
  With a Connected test account, Share with followers starts off for
  each of those drafts and keeps a chosen setting when switching types.
  Log a past session with nothing waiting uses the usual default. VoiceOver
  reads "Timer", "Add a thought", "Log a past session", "Details". Tapping
  a Thread chip, alone or among several, shows a tick and outline.
  Tapping again removes them.
  **Device B and iPad (TestFlight): looking only** — the arrangement in
  portrait and landscape, a section open beside the column, a narrow
  Stage Manager window, and larger text. On the iPad in landscape check
  that the tree is centred, with thread chips above the note and Details
  either side, and stays level with the panel when it opens.
  **Run 2026-12-13 on build 2137 (Samuel).** Device B: passed (looking
  only). Device A: passed for the home page, Save…, the timer panel,
  Show Tool Labels, the thread chip and VoiceOver, and for the
  correctness-pass items that need no Connected account (timer state,
  recorder then tuner, delete, editor Cancel, "<1m", dates, filter
  labels, sync wording). **Not run, blocked by C-113:** Device A's
  Apple Account shows "Confirmed 18+" in Settings, but Apple still
  answers Études with the old self-declared range (last share
  22 November; Revoke App Consent and cycling Share with Apps changed
  nothing), so Connected could not be reached there. The sharing start
  in Save… was then seen on Device B instead, with a throwaway sketch
  discarded unsaved: off as Thought and as Session, kept as set across
  a switch, and the usual default for Add session with nothing waiting.
  **The paywall, later the same day:** Connected was reached on Device A
  by installing the development-signed build 2137 over the cable and
  setting the Sandbox Apple Account's Age Assurance to "User 18+, age
  confirmed" (a TestFlight build ignores that setting). Seen: the offer
  state's renewal and cancellation lines; Continue tapped twice gives
  one Apple purchase sheet; the purchase completes and Connected opens
  at once. Not reproducible, because sign-in had already finished:
  leaving during preparation, and the sign-in failure message (both
  rest on `MembershipSelection` unit tests). Not seen: the
  standard-price state. **Blocking (client, before B-51):** Device A's
  test account blocked Samuel's own account, which it followed and was
  followed by: no "Block Not Finished" alert, the follows went in both
  directions, the account was listed under Blocked, Device B's feed
  lost the test account's posts, and Unblock cleared the list. Nothing
  was blocked from Device B. The two-device row below still waits for
  B-51. The permission prompts on Device A (after Reset
  Location & Privacy) and the iPad's looking-only checks also passed:
  both orientations, List beside the column with the timer running, a
  narrowed window, a new entry's sheet refusing to close silently, and
  "this device" in Leave Connected.
- [x] **External beta: build 2148 is with the outside TestFlight group
  (2026-12-13).** Samuel uploaded it from the Organizer as an ordinary App
  Store Connect build (Xcode's log: `testFlightInternalTestingOnly: false`,
  the 18.29 archive, no errors), added it to the outside group and
  submitted it; he reports it live with external testers the same day.
  Build 2137 was uploaded as
  "TestFlight Internal Only" (Xcode's upload log), so it can never go to
  outside testers. **Candidate: build 2148 (`642335c`)**, archive
  `Etudes 13-12-2026, 18.29.xcarchive` in `~/Library/Developer/Xcode/Archives/2026-12-13/`, from a
  clean tree. Against 2137's archive: the same files, entitlements and
  privacy manifest; `Info.plist` differs only in the build number and
  commit; no app source changed between them. 1.0, iPhone and iPad,
  minimum iOS 26.4, no StoreKit file, encryption flag false. Unit suite
  on this code with the local backend up: 1,499 run, 6 skipped, none
  failed. Tester notes, Beta App Review notes, limitations and the
  blocked member's refusal handling: `docs/testflight-external-beta.md`.
  Upload must be Distribute App → App Store Connect, not Internal Only.
  The blocked member's refusals (B-51): a follow across a block answers
  403 on production and the app takes back "Requested" with its ordinary
  "isn’t accepting follow requests" alert; a private reply answers 400
  and the app's reply call fails with nothing written (production with
  disposable members, and the app's own code on the local stack). That
  Comments then shows "Couldn’t Post" and keeps the draft is from
  reading the code; neither alert has been seen on a screen.
- [ ] Adult-only gate: `docs/qa-plan.md` Group AG on Device A (Release,
  Sandbox Apple Account), including AG0's cache-trap probe and the refusal
  count arithmetic.
- [x] **TestFlight checkpoint for the private sync** — run and passed;
  last on build 1949, 2026-11-20, and the phase closed that day with four
  qualifications (section E, "Sync implementation phase closed"). With
  the outside group since 2026-12-06 (build 2076). (Script written
  2026-11-04: `testflight-checkpoint-device-script.md` in
  `~/Library/Application Support/Claude/side-session-notes/local_6d93116d-9187-4503-8840-a388a10459a9/`;
  after section C's sync item). **Run 2026-11-10 on build 1908: parts 1
  to 4 passed; part 5 is blocked and was omitted** (record under "Sync",
  C-187 to C-189). Device A (iPhone 16e) and the iPad (TestFlight, fresh),
  both on Samuel's main Apple Account, which earlier text called the
  trial account; Device B unused. Part 5 needs a Connected identity
  verified disposable, separate from the fresh Sandbox purchase tester:
  Sign in with Apple on either device is Samuel's real account
  (`0f33f6b8…`). Switching the Apple Account under the existing install
  is not enough (its journal and state are bound to the main account):
  part 5 needs a **fresh install and a fresh journal made under the
  disposable Apple Account**, the Apple identity and the exact backend
  user id verified before anything is deleted, and a second writer to
  that account's iCloud journal that is not the iPad. In this order (same
  notes folder): **first** the sustained-upload trial,
  `sustained-upload-trial-script.md`, on a build carrying the send-gate
  observation (C-190), TestFlight on Device A and the iPad — **run
  2026-11-11 on build 1912 and passed** (record under "Sync"); **then**
  part 5 — **run 2026-11-11 on build 1914: completed, with an imported
  location reaching the backend (C-192) and a typed location undone
  (C-193); both corrected the same day and the affected cases rerun on
  build 1918, and the avatar read-back corrected and checked on build
  1922 the next day; records under "Sync"** — `part5-connected-isolation-script.md`, on a
  development-signed Release build with a dedicated simulator as the
  second writer, proved to sync before anything is measured. Part 5's
  coverage is therefore the Development CloudKit environment only. Parts:
  (1) pre-flight on the production container's Development environment
  with a development-signed Release build and the fixture — enable, the
  ≈ 830 MB first upload (C-174's one-send gate under load; its root cause
  is not verified, so a recurrence is recorded, not explained away),
  relaunches, the comparator over the cable (upgraded role, 0 failures),
  Offline and Waiting-for-Wi-Fi wording; (2) the populated upgrade with
  sync off: fixture into a development-signed Release install, opened once,
  then the TestFlight build installed over it, data kept, toggle still off;
  (3) explicit enablement on Production and a second large first upload;
  (4) the iPad restoring from the set-up card with the new progress
  wording, the four entry kinds, scores, lists, profile and avatar checked,
  then edits both ways incl. a rename seen without a relaunch (C-177) and a
  deletion; (5) a Connected member with sync on: a fresh Sandbox tester
  joins on Device A, a second writer changes location and avatar by sync,
  and the backend's `account_directory` row values, the avatar object and
  the API write log are read before and after (unchanged until the person
  edits on Device A, the positive control) — the unit-only
  isolation case (`SyncTestConnectedIsolationTests`) on a device — then
  Delete Account leaves the iCloud journal and the restore card brings it
  back. The TestFlight installs turned out to be readable over the cable
  (devicectl, 2026-11-10), so parts 2 to 4 have state files and container
  copies as well as the screen.

## E. After launch / known limitations (not release work)

- Sharing: the late-commit race family (S1), retention hygiene (D2/D3), the
  wider sharing redesign.
- Supabase ticket SU-478356 (physical deletion and retention). Don't wait on it.
- G7: first real expiry cleanup, earliest 2026-11-01, happens on its own.
- Gate 6 part 3: production grant at the first real subscription.
- B-34 (shadow telemetry blind to denied writes). Observability only.
- Invitations, recorder R1 diagnostics.
- **Private sync trial, Checkpoint 1: passed 2026-10-18.** Separate "Études
  Sync Test" installs (`SyncTest` configuration, bundle id
  `com.samueldixon.motivo.synctest`, development container
  `iCloud.com.samueldixon.motivo.synctest`, code under `MOTIVO/SyncTest/`,
  `#if SYNCTEST` until the 2026-11-04 integration) on Device B and the iPad Pro 11" M4 (iPadOS 27.0.1),
  same iCloud account, no Connected. `CKSyncEngine` with Core Data
  persistent-history change tracking across every context, an outbox and
  history token written atomically together, Session and Attachment
  records, media as `CKAsset` files materialised at `Documents/<id>.<ext>`,
  attachments held until their session arrives, record-level conflict rule
  by `userModifiedAt` with the loser's text logged, journal bound to the
  iCloud user record and never deleted on account events. Model V11 adds
  preserved ids and `userModifiedAt` (lightweight). Passed: Thought and
  photo both ways, edit, offline conflict, interrupted sync with relaunch,
  deletion; 11 unit tests. **Finding: `CKSyncEngine` needs silent pushes**
  (`aps-environment` plus `remote-notification`); without them the device
  never learns the database changed. Études proper has no push capability
  yet, so shipping sync needs it. Untested: account sign-out, per-app iCloud
  off, account switch, large media, Scores/lists/profile, Connected. Still
  separate: profile name/avatar/location sync (2–3 days plus the
  `ProfileView` save-observer isolation fix).
  **Checkpoint 2, representative subset: passed 2026-10-18.** Études Dev's
  container was copied read-only from Device B (`devicectl`, file by file;
  the directory form fails), verified by `docs/sync-trial/verify_container_copy.py`
  (112 sessions, 83 attachments, 102 files, 832 MB, nothing missing), and a
  subset from 2026-07-01 built through Core Data with the app's model by
  `docs/sync-trial/make_subset.swift` (22 sessions, 24 attachments, 236 MB;
  scratch, Connected caches and backend ids stripped). Pushed into a fresh
  iPhone Sync Test install: bootstrap uploaded 46 records / 187.6 MB in
  ~20 s. Empty iPad cold-imported everything in ~70 s; counts match; media
  opens; a star toggled on the iPhone appeared on the iPad at once. Études
  Dev untouched. **Findings:** the per-attachment privacy map
  (`AttachmentPrivacy.json`) isn't synced and defaults to private, so the
  iPad's journal cards hide thumbnails and attachment counts (must move onto
  the Attachment record for shipping); the `Instrument` relationship is
  needed (an entry showed "Instrument" where the iPhone shows "Bass
  Guitar"); owner-key adoption did not fire on the iPad (records carry the
  owner; early exits now logged). The full copies live outside the repo in
  `~/Documents/Xcode projects/EtudesDev-container-copy-2026-10-18` and
  `…/EtudesDev-subset-2026-07-01`.
  **Checkpoint 2, full history: passed 2026-10-19.** The whole journal
  (112 sessions, 83 attachments, 679 MB; prepared by `make_subset.swift`
  with cutoff 2000-01-01, verified) uploaded from a fresh iPhone Sync Test
  install in ~75 s (195 records); the empty iPad imported all 195 records
  in 4 min 48 s, owner key adopted, every entry and medium opening, new
  Thoughts still crossing. **Findings:** (1) deleting records server-side
  for the reset left tombstones that a fresh engine applied to the restored
  full copy, removing 47 real entries from the trial copy (Études Dev
  unaffected); a restored backup after deletions elsewhere would lose them
  the same way, so resets delete the zone (diagnostics button) and the
  product must state that sync is not backup; (2) the engine delivers a
  cold import only after every asset in the batch has downloaded, so the
  journal is empty for ~5 min and then complete: a visible first-sync state
  is needed; (3) owner adoption had never been wired to the engine (fixed).
  **Trial complete.** Untested remains as listed: account sign-out, per-app
  iCloud off, account switch; Scores, privacy map, Instrument/Tag
  relationships, profile; Connected with sync on.
  **Stage B, identity: passed 2026-10-19.** The bound private zone is the
  journal; no new identifier. One Apple user id (K1, `Session.ownerUserID`)
  or none per journal, enforced (`JournalOwnership`): a device without a
  key adopts the journal's single owner only after its first complete fetch
  and over the whole store; a device with a key is never overwritten; mixed
  owners are kept, reported on the diagnostics screen and held back from
  upload. Upload eligibility is ownership alone, never a screen filter.
  Ownership is merged separately from content (`JournalImporter`): an
  owner-only change is not a user edit, never beats a notes edit and never
  re-sends media (both arrival orders unit-tested); `Attachment.ownerUserID`
  is not synced and follows the session. Custom instruments and activities
  sync without an owner and are stamped with the local install key
  (`local:<install>`) on import; duplicates by normalised name collapse to
  the smallest id on every device, keeping the loser's order and visibility.
  Saved Lists sync as records by id (two lists with the same name both
  survive). Stores looked up under "no owner" (Lists and list settings,
  ensembles, tint maps, saves, profile location and avatar) are copied into
  the owner scope once per owner, never overwriting, never deleting the
  source (`JournalOwnerStoreMigration`). Adoption sets the Keychain key and
  nothing else: no Connected session, publishing, directory or avatar work.
  C-114 refusal and withdrawal unchanged; the sign-in's local half is now
  `AuthManager.applyLocalSignIn`. 20 unit tests (`SyncTestIdentityTests`).
  Device run on fresh Sync Test installs with disposable data (Études and
  Études Dev untouched): two Solo journals made in Airplane Mode (2
  sessions, a photo, a saved list, a custom instrument each) converged to 4
  sessions, both lists, one instrument, media both ways, re-import without
  duplicates; an iPad notes edit against the iPhone's owner step kept the
  notes, took the owner, media bytes unchanged; the iPad adopted the owner
  with no Connected identity and all content intact; a different owner was
  refused; the withdrawal kept the key and a Thought still crossed.
  **Findings:** (1) a change of list lookup scope was sent as two deletions
  and applied on the other device — fixed (a scope change never infers
  deletion; the no-owner stores are merged on whichever launch first sees
  the key); the lists came back from the untouched "device" copies. The
  production sign-in has the same lookup move without the merge (C-116).
  (2) Clearing the owner key while the journal holds owned entries re-adopts
  it at once, by the rules; the trial reset button now suspends the rules
  first. (3) Editing the other device's session is blocked until the
  Instrument relationship syncs (`AddEditSessionView` Save needs an
  instrument object). (4) Launching in Airplane Mode needs no relaunch: the
  iCloud account check passes from the system's cache even on a fresh
  install (an assumption at the time, corrected in stage C). (5) `ProfileStore`
  hydration writes the backend id as a custom-row owner (C-117, separate).
  **Pre-shipping requirement, erase (Samuel, 2026-10-19):** removing local
  data from one device must not silently delete the private iCloud journal
  or the copies on other devices; deleting the journal everywhere needs a
  separate, explicit action; pausing sync alone must not leave local-reset
  deletions queued for when sync resumes; the implementation must define
  and test what happens when sync is re-enabled. Today `LocalFactoryReset`'s
  batch deletes would be tracked as deletions. Not a stage-B change.
  Hands-on: agent ≈ 1 h implementation and tests, ≈ 35 min device-run fixes,
  ≈ 25 min waiting on builds; Samuel ≈ 40 min at the devices, ≈ 25 min
  waiting on fixes. Reset rule: Delete server zone, Clear owner key (both
  devices), delete both apps, reinstall.
  **Stage C, session round trip: passed 2026-10-20.** (1) Profile instruments (`Instrument`, what
  `Session.instrument` points at) now sync by id and name; a session and a
  custom-instrument mirror carry their instrument link (`instrumentRef` +
  `instrumentName`). A link resolves by id, then by a recorded alias, then
  by name against this device's instruments, and only then creates the row
  under the local profile with the sender's id. Two devices that each had
  "Cello" before they met keep their own rows and an alias maps the other
  device's id (nothing deleted or re-keyed, so per-instrument list settings
  keep working); a rename reaches the aliased row; an Instrument deleted on
  the other device is removed here only when it is the same row. Instruments
  are sent before sessions. This is what lets the editor save the other
  device's sessions (`AddEditSessionView` Save needs an instrument object).
  (2) A failed first iCloud check (offline, or no iCloud account yet) is no
  longer terminal: the journal and pending work are kept, the check is
  retried on a 5/10/20/40/60 s backoff and at once when the network path is
  satisfied (`NWPathMonitor`), and a later CloudKit sign-in event starts
  the engine rather than "resuming" one that never started. Network
  unavailability is never treated as an account change; a bound-account
  mismatch still pauses and is not retried. (3) C-116 fixed in production
  (`0bc7891`, separate commit): `LocalOwnerStoreMigration` runs once per
  owner from `applyLocalSignIn`; the trial's adoption path uses the same
  code. Verified by tests: both sides holding lists merge by id with
  neither lost; the same name twice stays two lists; repeat or interruption
  neither loses nor duplicates; a scope change never produces cloud
  deletions; a list deleted after the merge is not brought back. The other
  merged stores: ensembles by id, tint entries and saves by key (union);
  per-context list settings and autofill flags are single values, so where
  both scopes set the same context the owner's value stands and the
  pre-sign-in value is left in place but not applied (reported, not
  changed). 9 unit tests (`SyncTestInstrumentSyncTests`); Debug, Release
  and SyncTest build. **Device run (Sync Test installs, disposable data,
  Études and Études Dev untouched):** the iPhone's stage-B sessions gained
  their instrument on the iPad and could be saved; a new iPhone session
  with Viola, notes and a photo opened on the iPad with the right
  instrument and photo, was edited and saved, the edit reached the iPhone,
  and a title edit went back at once; an iPad started in Airplane Mode kept
  a Thought pending and sent it on reconnect without a relaunch; a fresh
  iPad install launched offline imported all 18 records on reconnect,
  aliased both devices' "Oud" ids to its own, created "Viola", and sent its
  Thought with no media re-sent. **Findings:** (6) an edit to a session
  that had arrived by sync was sent with the notes the engine had imported
  (the long-lived import context's cached copy; the iPhone never saw the
  iPad's edit) — fixed, outgoing records and send conflicts read a fresh
  copy, unit-tested (C-118); (7) editing a session re-saves its attachments
  and each save re-sends the media file, 4 MB per edit here — a cost for
  the inventory stage (C-119); (8) an owner-only pending save meeting its
  own server copy is logged as a tie conflict with identical content —
  noise, to tidy; (9) the retry for a failed first iCloud check is
  unit-tested only: not reachable on these devices (see stage B (4)).
  Hands-on: agent ≈ 14 min items 1–3, ≈ 12 min device-run fix, ≈ 20 min
  waiting on builds; Samuel ≈ 22 min at the devices, ≈ 8 min waiting.
  **Stage D, media and conflict noise: passed 2026-10-20.** An outgoing
  attachment record carries its file only when the file is new to the
  server or its SHA-256 differs from what the server holds (`fileHash` on
  the record; `JournalAssetPolicy`; a size/mtime cache so an unchanged file
  is hashed once). A metadata edit sends the record alone and CloudKit keeps
  the asset. A replaced file arrives with a new hash and is written into
  place, the old file removed, no duplicate attachment; the creator's own
  file is otherwise never touched. Owner-only pending saves are flagged
  (`JournalSyncPendingChange.ownerOnly`), sent as a partial record (just
  the owner key), and are never a content conflict: the server's content is
  taken and the owner re-sent; a genuine concurrent edit is still reported
  with its losing text. Diagnostics now separate record counts from media:
  "Media uploads" (files set on sent records, bytes), "Attachment records
  sent, metadata only", "Media downloaded (transport)" and "Media written
  to this device". 8 unit tests (`SyncTestMediaTests`). Device run
  (disposable session, 35 MB video): initial upload 1 file / 35 MB, played
  on the iPad; title, notes and instrument edits arrived with Media uploads
  unchanged (a session edit does not touch the attachment record at all);
  a PDF added (+1 upload) and renamed arrived with uploads unchanged and
  one metadata-only attachment record; a photo added during Airplane Mode,
  once with reconnect and once with a relaunch while offline, uploaded
  exactly once each, opened on the iPad, two attachments on both devices.
  **Replacement (22:25):** the 35 MB video trimmed and replaced in place
  on the iPhone sent 4 attachment records with 1 media upload (3.8 MB, the
  clip) and 3 metadata-only; the iPad logged "Replaced media for … from the
  other device", the trimmed clip plays there, same attachment set, no
  duplicate. **Interrupted transfers (2026-10-21, 80 MB clips from Photos,
  Network Link Conditioner 3G):** (a) ~15 s of Airplane Mode after
  "willSendChanges" never surfaced to the engine — no failure event, the
  same send invocation completed 3 min 25 s after it began; whether bytes
  were resumed or re-sent beneath CloudKit is not observable from the app.
  (b) Force-quit after "willSendChanges": after relaunch the outbox still
  held the attachment and its session; under the throttle every retry ran
  exactly 3 min and ended "cancelled with an error" (CloudKit's
  per-operation timeout), four cycles, each a restart; with the throttle
  lifted the next send completed in a minute (84 MB, one upload, no
  duplicate), the clip plays on the iPad. So: pending work survives
  termination; a retry restarts the operation; a large asset on a link
  too slow to finish within the operation timeout cannot complete until
  the link improves (C-120). **Isolated PDF rename, iPad counters before →
  after:** Records received 44 → 45; asset bytes delivered by CloudKit
  237.3 → 248.7 MB (the PDF, ~11 MB, fetched again); bytes written to media
  storage 218.8 → 218.8 MB. **What the measurements establish:** no file was set on any
  record sent for a metadata change (upload count and bytes unchanged,
  record counts rising). On the receiving side, with the current record
  structure and fetch implementation, changing attachment metadata can
  cause the unchanged asset to be fetched again; "Asset bytes delivered by
  CloudKit" sums the sizes of asset files handed to the app with fetched
  records and is not a network measurement. Asset-field exclusion through
  lower-level fetch operations, or a separate record for frequently edited
  metadata, are options to assess before metadata edits to large audio or
  video become frequent; neither is started. **Findings:** (10) audio and video renames
  live in the per-device title store (C-47), not on the record, so they do
  not sync; only PDF renames write `displayName`. That is the "attachment
  titles" inventory item: writing `displayName` at the two rename sites and
  reading it in the viewers. Not started. C-119 fixed.
  Hands-on: agent ≈ 15 min implementation and tests, ≈ 10 min waiting on
  builds, ≈ 5 min diagnosis and records; Samuel ≈ 25 min at the devices,
  ≈ 5 min waiting. Completion checks (20–21 Oct): agent ≈ 15 min, ≈ 2 min
  waiting; Samuel ≈ 35 min at the devices, ≈ 12 min waiting on throttled
  sends. Untested: a mid-transfer cut on an unthrottled link long enough
  to fail an operation (the ~15 s cut did not); recovery after a device
  restart rather than an app force-quit.
  **Stage E, account change and erase/unlink: passed and accepted
  2026-10-21; final build 1833 (`32d9075`)** (unit tests, simulator, Device A
  account switch, iPad/iPhone sections 1–4, final erase check on 1833; two
  defects found on device and fixed, C-124 and C-127).
  One account guard (`JournalAccountGuard`: bound user, current user,
  unlinked, removal flags) is asked by outgoing batches, fetched zone and
  database changes (imports AND remote deletions), list imports and the
  manual Fetch/Send controls; until now only sends were guarded (C-122).
  When it refuses, the `CKSyncEngine` instance is dropped, not merely
  ignored: nothing is fetched from or sent to a non-bound account, its
  state serialization is never saved, and events from a dropped instance
  are discarded; on return to the bound account a new instance is built
  from the last state saved while bound. Account changes reach one
  `reconcile` path from the engine's event and the system `CKAccountChanged`
  notification; a failed check retries on the stage-C backoff (one timer)
  and on network return. Paused states, all keeping the journal and the
  outbox: Waiting for iCloud (no account, signed out, or iCloud off for the
  app; retried), Linked to a different iCloud account (not retried;
  re-evaluated on the next account change), Unlinked (persisted; explicit
  re-enable), Local copy removed (persisted; explicit re-enable), Local
  removal in progress. Local saves reach the durable outbox in every state;
  only transport waits for an engine. **Unlink** persists; the outbox is
  kept and history keeps feeding it. **Local removal** (`JournalLocalRemoval`):
  the production erase `LocalFactoryReset.perform` is bracketed under
  `#if SYNCTEST` (no third caller): *begin* writes the marker, empties the
  outbox and drops the engine in one atomic write before the first row is
  deleted; the change tracker discards history while the marker is set;
  *finish* fast-forwards the history token recording nothing, clears server
  knowledge, hashes, held files, list fingerprints, aliases and engine
  state, and leaves sync off. An interrupted removal is completed at the
  next launch before any engine exists. **Re-enable**: retained copy on the
  bound account resumes with the outbox and history; removed copy gets a
  fresh engine that fetches the cloud journal again (binding kept, so a
  different account still stays paused); the `JournalSyncEngine` object is
  rebuilt so the post-erase install key is current. Connected account
  deletion runs through the same bracket, so its local reset cannot reach
  the private iCloud journal. 9 unit tests (`SyncTestAccountAndEraseTests`;
  54 SyncTest tests green): the guard for every state; the erase's batch
  deletes DO reach persistent history as deletions without the marker
  (C-121, the hazard demonstrated) and are discarded with it, before and
  after a relaunch; an interrupted removal recovered at launch queues
  nothing; re-enable after removal imports the cloud journal once; unlink
  persists with pending work and edits made while unlinked; pending work
  survives sign-out, switch and relaunch and resumes only for the bound
  account; a wiped list library infers no deletions. Debug, Release and
  SyncTest build. **Simulator run (iPhone 17 Pro simulator, no iCloud
  account, fresh Sync Test install):** a Thought made while "Waiting for
  iCloud" sat in the outbox and survived relaunch; Unlink persisted across
  relaunch with the outbox intact, a session made while unlinked joined it,
  Re-enable kept all three; Simulate interrupted removal then relaunch:
  recovered at launch, outbox empty, "Local copy removed", Re-enable
  returned to Waiting for iCloud with nothing stale; Profile → Erase All
  Études Data with a pending Thought: bracket logged begin/finish, outbox
  emptied, no deletion queued, sync off, app at first launch. **Fixed on
  the way:** the first failed iCloud check scheduled two retry timers (the
  path monitor's initial callback), and the diagnostics list was
  re-identified on every status change, resetting its scroll (C-123).
  **Device coverage still needed (Samuel, script in the notes folder):**
  per-app iCloud toggle with pending work and an edit while paused;
  unlink/reconnect across the two devices; interrupted removal and the
  production erase on the iPad's disposable copy with the cloud and iPhone
  checked unchanged and the journal fetched back. **Account switch, Device A
  (SD beta burner, iPhone 16e, iOS 26.6.1), 2026-10-21, passed.** Device A
  is on its own Apple Account (iCloud user `_bf8836ca…`), not the trial's
  (`_cd10ca7e…`); Sync Test was installed beside the untouched Études
  Release 1818 and the same install carried through A → main account → A
  with no reinstall or clearing. On A: "DA-1" sent, then offline "DA-2" with
  a photo made pending and the app force-quit; the state file over the cable
  showed the two pending changes, records sent 2, binding `_bf88…`, and the
  same after the device-wide sign-out and sign-in (both app containers kept;
  iOS's "previous data will be removed" covers synced system data only). On
  the main account: paused at launch with "linked to a different iCloud
  account", Fetch now and Send now refused (logged), "DA-3" made and queued
  (outbox 3), force-quit and relaunch paused again with Fetch refused; no
  engine activity, server knowledge and sent count unchanged; the iPhone's
  zone stayed at 27 records with no DA entry while an "E5" Thought from the
  iPhone synced normally and never reached Device A. Back on A: the system
  account notification rebuilt the engine from saved state without a
  relaunch ("Engine built from saved state (iCloud account changed
  (system))") and 2 s later it sent exactly 3 records with 1 media upload
  (2.9 MB), no conflicts, nothing held back; A's zone holds 5 records
  (Instrument, DA-1, DA-2 + attachment, DA-3), the iPhone's 28 (27 + E5),
  and the two sets of record ids share nothing; after a relaunch Device A
  shows DA-1/2/3 once each with the photo and no E5. Two accidental taps on
  the diagnostics "Reset engine state" button (beside Probe zone) during
  the run rebuilt a fresh engine and re-imported the whole zone by id on
  each device, with no duplicates and no loss; the button now sits on its
  own row behind a confirmation. Unit tests cover the guard sequence and
  the device run covered CloudKit's real account-change delivery.
  **Limitations/decisions:** no automatic migration or merge between
  accounts; after a removal the binding is kept (a new account on an erased
  device needs the binding cleared, not built); whether CloudKit completes
  an upload in flight when the engine is dropped is not observable, and the
  outbox re-sends it (same record id, tie goes to the server, no duplicate);
  the per-app iCloud toggle's exact CloudKit error is to be observed on
  device; "Delete my journal everywhere" is outside this stage.
  **iPad and iPhone run (Sync Test installs, disposable data, 2026-10-21
  13:12–14:03), all four sections passed; state files read over the cable
  at each step.** (1) iCloud off for the app: a Thought with a photo made
  offline (outbox 2), the Études Sync Test toggle under Saved to iCloud
  turned off, network back: the system account notification fired, the
  check failed with "No iCloud account is configured", engine dropped and
  "Signed out of iCloud, or iCloud is off for this app; journal and pending
  changes kept"; a notes edit merged into the pending save; relaunch paused
  again, outbox 2; toggle back on: the backoff retry rebuilt the engine
  ("Engine built from saved state (retry)"), 2 records and 1 media upload
  (686 KB) sent once, the iPhone shows the edited Thought once. So iCloud
  off for the app is indistinguishable from signed out to CloudKit, and is
  handled as such. (2) Unlink on the iPhone: engine dropped, a Thought made
  while unlinked queued (outbox 1) and kept across relaunch, Fetch now and
  Send now refused three times, the iPad's Thought sent meanwhile not
  imported; Re-enable sent the pending Thought. **Defect (C-124):** the
  iPad's Thought did NOT arrive on re-enable, nor on a manual fetch: an
  engine rebuilt from saved state was answered "no changes" by CloudKit's
  daemon, because the push for that change had arrived while no engine
  existed to act on it; the same had happened to the iPad that morning
  after a push-triggered background launch (the engine is now built after
  the asynchronous account check, so the push preceded it). Nothing was
  lost: a later change on the iPad pushed again and the iPhone fetched both
  (the engine's token was still old). Fixed the same hour: on every
  activation of an engine from saved state the app runs its own
  `CKFetchDatabaseChangesOperation` against a token it keeps after each
  fetch cycle (`catchUpToken`); if the Journal zone moved meanwhile the
  engine is built fresh and refetches the zone. Re-checked on device: unlink,
  a Thought from the iPad, Re-enable → "Catch-up: the zone changed while no
  engine was running; building a fresh engine", 35 records refetched by id,
  no duplicates, the Thought present with no further push. Cost: a full
  refetch (records and, unless CloudKit's asset cache still has them, their
  files) on an activation that follows a missed change; how often that
  happens in use is not known, so it is not called rare. A delta catch-up
  through the app's own zone fetch is the better long-term shape and is
  kept beside the receiver-download optimisation item. (3) Interrupted removal
  on the iPad: rows deleted and the app exited before finish; relaunch
  recovered it ("2 leftover row(s) removed locally", finished, outbox 0,
  sync off); the iPhone's zone unchanged at 35 with the database probe
  reporting no zone changes; Re-enable built a fresh engine, 35 records
  back, the Oud instrument aliased not duplicated, the iPad's own
  instrument rows re-sent by the post-removal bootstrap (same ids, metadata
  only). (4) Offline erase: Airplane Mode and Wi-Fi off, "E4 pending before
  erase" made (outbox 1, confirmed unsent), Erase All Études Data while
  still offline, set up again; diagnostics "off (local copy removed)",
  outbox holding only the new setup instrument; back online no send; the
  iPhone's zone still 35, no zone change, no E4; Re-enable: fresh engine,
  35 records back, Journal matching the iPhone, E4 gone as defined.
  **Also seen:** the engine dropped at the erase was still alive five
  minutes later and attempted a scheduled fetch, ignored by the guard as
  designed ("Event from a dropped engine ignored"); the ownership rules ran
  during the erase, after the owner key was deleted and before the rows
  were, and re-adopted the owner (C-126, fixed: no evaluation while a
  removal is in progress); and the iPad's background launch while locked
  logged "Adoption stopped: the owner key holds a different value" because
  the Keychain was unreadable (C-125, open, harmless).
  Hands-on: agent ≈ 15 min reading and design, ≈ 20 min code and tests,
  ≈ 20 min simulator run and the two fixes, ≈ 20 min guiding the Device A
  run and reading state files, ≈ 25 min guiding the iPad run, ≈ 15 min
  diagnosing and fixing C-124 (code, tests, install); ≈ 12 min waiting on
  builds and test runs beyond what overlapped with the simulator work,
  ≈ 8 min waiting during the device runs. Samuel: ≈ 35 min at Device A and
  the iPhone plus ≈ 15 min on iCloud sign-out/sign-in prompts; ≈ 40 min at
  the iPad and iPhone plus ≈ 10 min waiting on the C-124 fix and fetches.
  **Final check (build 1832, then 1833 `32d9075`, iPad, corrected offline
  sequence):** on 1832 the erase ran with no ownership line between "Local
  removal begun" and "finished" (C-126 held), queued no deletion, left sync
  off; the iPhone's zone unchanged (36, no E7). The log also showed an
  activation that had stalled in the catch-up check during an offline
  relaunch, completing when the network returned and building an engine on
  the removed copy for ~20 ms before the queued re-check dropped it; it
  fetched and sent nothing (C-127, fixed in 1833: an activation that awaited
  abandons itself when a dormancy generation or the guard's decision moved
  meanwhile; the catch-up call is time-boxed at 15/20 s). Repeated on 1833
  with the offline relaunch included: the relaunch settled on Running after
  the time-out, the erase dropped the live engine, nothing between begin
  and finish, outbox only the setup instrument, back online no send, the
  iPhone's zone 37 with no E8, Re-enable rebuilt fresh, Journal matching
  (38 records both sides), owner adopted after the first complete fetch.
  **Qualifications kept for the shipping record (Samuel, 2026-10-21):**
  dropping an engine does not immediately stop all its activity (a dropped
  instance attempted a scheduled fetch five minutes later); the account
  guards and the rejection of stale-engine callbacks remain essential, and
  a focused code review of those protections and the durable erase
  sequence is required before enabling production sync (no broad review
  commissioned). The catch-up performs a full refetch in some
  circumstances; it stays beside receiver-download optimisation and is not
  described as rare without evidence from use. Final-check time: agent
  ≈ 20 min including the C-127 fix, ≈ 7 min waiting; Samuel ≈ 25 min at
  the devices, ≈ 10 min waiting on the 1833 build.
  **Stage F, journal metadata: passed 2026-10-21; final build 1840
  (`8fe4a28`).** Already synced before: session fields (incl. `isPublic`,
  `areNotesPrivate`), PDF `displayName`, the thumbnail star, media by hash,
  instruments, lists. Not synced: audio/video titles (per-device UserDefaults
  store, C-47), the attachment privacy map (file), favourites (saves in
  UserDefaults per viewer), selected PDF pages (UserDefaults). **Design:** the
  side store becomes a field of the owning record and Core Data stays the
  clock. Under SYNCTEST each write point (the single title writer,
  `AttachmentPrivacy.setPrivate`, `PDFSelectedPagesStore.setPages`,
  `FeedInteractionStore.toggleSaved`) also touches its row through the
  `metadata` author, so `userModifiedAt` stamps as a user edit, history
  queues the row (a stamp-only change under that author counts and is never
  owner-only), and the record builder reads the side store; a title also
  lands on `Attachment.displayName`. Fields: `isPrivate` 0/1, `selectedPages`
  JSON ("[]" = whole document), `isSaved` 0/1, `displayName` ("" = no name /
  cleared); an absent field is no information and leaves the receiving store
  alone, so private-by-default still applies where no choice exists. Imports
  write the stores store-only (no hook, no loop), and the title import
  removes per-device overrides so an older local name cannot hide a synced
  one. Metadata sends never carry the file. **Migration** once per device,
  idempotent, flag last: rows with side-store values are queued as
  `metadataOnly` with their existing stamps (titles moved to `displayName`
  under the unstamped `migration` author); meeting a server copy without
  the fields they stay queued and go on top of its change tag, meeting one
  with the fields they yield; a later real edit elsewhere still wins. The
  trial's Solo installs have no privacy toggle in the UI (Connected only), so
  diagnostics flips the newest attachment's choice; the privacy entries
  themselves exist in Solo (every attachment gets an explicit "shared" at
  creation). 13 unit tests (`SyncTestMetadataTests`), 69 SyncTest tests
  green; Debug, Release and SyncTest build. **Device run (iPhone and iPad
  Sync Test installs, disposable entries, state files read over the cable):**
  (1) migration, fixture made on 1833 (a Thought with an audio clip renamed
  `MIG audio name`, its PDF set to page 1, the row hearted): on 1836 the
  iPhone queued 1 title, 11 privacy choices, 1 page selection, 1 favourite
  and sent them metadata only; the iPad showed the name, "Page 1", the heart,
  and the Journal cards that had had no thumbnail since Checkpoint 2 now show
  one (the explicit privacy entries arrived). (2) Titles both ways on 1838,
  metadata only (media uploads unchanged at 15 files); a cleared video name
  arrived as the default label; names survived relaunch. The viewer treats
  an empty audio name as "leave it" by design (video and the editor's
  attachments card can clear), so audio clearing was exercised through the
  video. (3) Privacy both ways on 1839 through the diagnostics control.
  (4) Favourites both ways. (5) PDF pages both ways including the return to
  the entire document. (6) Offline on the iPad: rename, heart, privacy flip
  and page selection made in Airplane Mode, kept across a relaunch while
  offline, sent on reconnect as 3 records with 0 media uploads, all four
  present on the iPhone. **Defects found and fixed during the run:** (a) on
  first launch of 1835 the migration's 15 queued rows were all dropped: the
  same launch refetched the whole zone and every refetched copy met its
  queued row with an identical stamp (tie → server), and old-format records
  without `displayName` wiped the migrated names; fixed in 1836
  (`metadataOnly` rows survive a copy without the fields; absent
  `displayName` is no information; this build always writes it). (b) The
  migration's sends re-uploaded 3 files, 10.9 MB, whose server hash the
  iPhone had never learned (pre-stage-D attachments); fixed in 1837
  (metadata sends are asset-free whatever the device knows). (c) A privacy or
  page touch on an attachment was discarded by the tracker's
  ownership-only rule; caught by a unit test, fixed in 1838. (d) Journal rows
  showed a favourite written by the import only once rebuilt; the rows and
  the detail screen now re-read it on the store change (1840). **Measured:**
  one rename on the iPad re-saved the session's 6 attachment records
  (metadata only on the sender) and the iPhone fetched **267 MB** of
  unchanged asset data for them and wrote 0 bytes (C-130: the receiver
  fetches the asset of every changed attachment record; stays a separate
  inventory item). The catch-up's full refetch ran on **every relaunch after
  the other device had written while this app was closed**: three times on
  the iPhone and once on the iPad today, 39–41 records each, up to 203 MB of
  asset transport when the daemon's cache was cold (C-131). **Limitations:**
  whole-record conflict rule, so two devices editing different metadata of
  the same row at the same moment keep only the later record; two devices
  holding different per-device titles for the same clip at migration keep
  whichever migrated first; privacy is not a user action in Solo; hearts and
  titles sync under the viewer scope of the owner key (an un-owned journal
  syncs favourites under "unknown"). Hands-on: agent ≈ 20 min reading and
  design, ≈ 35 min code and tests, ≈ 30 min fixes during the device run,
  ≈ 25 min guiding and reading state files; ≈ 25 min waiting on builds and
  tests. Samuel: ≈ 50 min at the devices (fixture, migration, six sections,
  the isolated measurement), ≈ 25 min waiting on the five builds.
  **Stage G, receiver-download optimisation (C-130, C-131): passed
  2026-10-21; final build 1844 (`e9363ab`).** (1) *Why one rename saved six
  attachment records.* Two sources, found with a tracker diagnostic that logs
  each attachment update's changed keys and author: the editor's Save ran
  `AttachmentCommitService.applyThumbnailFlags`, which set `isThumbnail` on
  every attachment of the session to the value it already had; and the
  editor's "apply pending replacements" step wrote every attachment's
  resolved `fileURL` back (the map holds all existing attachments, not only
  replacements), which after each reinstall differs from the stored path
  because the app container moves. Both fixed at source (write only a value
  that changes; write `fileURL` only for a different file), with two nets
  under SYNCTEST: the stamp observer drops keys set to the value they
  already hold, and a `fileURL`-only change counts as content only when the
  file's hash differs from the server's. An ordinary rename now queues one
  record. (2) *Record layout.* An attachment's name, star, privacy choice and
  page selection live on a small `AttachmentMeta` record ("<id>-meta"); the
  content record keeps kind, dates, session link, file and hash. A metadata
  edit queues only the meta record, so the engine's own fetch delivers a
  small record and never the file; a content change still carries the file
  by the stage D hash rule. Meta records arriving first are held; legacy
  fields on an old content record count only until a meta record is known;
  deleting an attachment deletes both records; a meta deletion alone deletes
  no row. Attachment ids, session links, files and side stores are
  untouched. One-time transition: every attachment queued its meta record
  (13 small records per device, 0 media) and a records-only pass
  established the app's own zone token (41 and 54 records, 0 files). (3)
  *Incremental catch-up.* When the database check says the zone moved while
  no engine ran, the app fetches the zone's delta with its own zone token and
  without the asset field, imports it through the importer, and fetches a
  file only for attachment records whose hash this device does not hold; the
  engine keeps its saved state. A fresh engine remains the fallback for an
  expired token or a deleted zone, logged and shown as "Last catch-up".
  7 unit tests (`SyncTestReceiverTests`), 76 SyncTest tests green; Debug,
  Release and SyncTest build. **Device run (iPhone and iPad Sync Test
  installs, state files read over the cable before and after each isolated
  operation; counters are records sent/received, sender media uploads, asset
  bytes delivered to the app, bytes written to media storage):** isolated
  rename through the editor path: iPhone 1 record sent, 0 uploads; iPad 0
  asset bytes delivered, 0 written (on 1842 the same rename still sent six
  content records and delivered 378 MB, which is what exposed the path
  rewrite). Privacy, page selection and heart: three small records, 0 asset
  bytes delivered either way. Relaunch catch-up: iPad closed, iPhone renamed
  and hearted, iPad reopened: "Catch-up (the zone changed while no engine
  was running): 2 changed record(s), 0 deletion(s), 0 file(s) fetched",
  engine built from saved state, both changes present; offline variation:
  the check timed out, the engine came from saved state, and on reconnect
  its own fetch brought the change, 0 asset bytes, no full refetch. New
  photo: 1 upload 4.68 MB, iPad delivered and wrote 4 675 267 bytes; replaced
  photo: 1 upload 2.44 MB, iPad wrote 2 438 816, one attachment, no
  duplicate. Interrupted 84 MB clip (force-quit after Save, relaunch): sent
  once, iPad delivered and wrote 84 085 390 bytes once, plays. Deletions:
  an attachment as two remote deletions (content and meta); a session as 4
  deletions through the iPhone's relaunch catch-up, nothing resurrected.
  Existing trial journal intact through the transition, 0 held metadata
  records. **Fixed during the run:** a heart imported by the relaunch
  catch-up landed under the placeholder viewer scope (the scope was read
  after the catch-up; C-133). **C-134, investigated from the evening's
  state-file snapshots (after Samuel's clue that one clip was renamed
  repeatedly):** the 191 MB fetch at 21:28 delivered the eight content
  records the iPhone had itself sent at 20:58 and 21:09 (the C-132 path
  rewrites, including the repeatedly renamed clip 685EE81F and the newest
  video F2094F40) plus two meta records; the 2.4 MB at 21:53 was its own
  replaced-photo content record sent at 21:46. Every rename since 1842
  logged `["displayName", "userModifiedAt"] → meta`: renaming never saved
  the content record. The engine's serialized state hash changed only on
  fetches and engine builds, never after a send (unchanged across the 20:58,
  21:09, 21:32, 21:36 and 21:46 sends), so after a relaunch the engine
  fetches with a token that predates its own sends and gets them back with
  their files. Recurring, not one-time: after any relaunch that follows a
  content send with no fetch in between; metadata echoes are small. **Fix
  (build 1846), as first built:** after a send that saved content records the
  engine fetched once ~3 s later while the app was alive, so the persisted
  state passed its own writes; and a delivered record whose change tag this
  device already holds is skipped (no import work) and counted in diagnostics
  as "Own-write echoes" with the asset bytes that came with it. **Acceptance
  2026-10-26 (iPhone and iPad on 1846), CORRECTED the same day (C-135):**
  the post-send `fetchChanges()` trapped inside CloudKit on every call, so
  the "relaunches" in that acceptance after the photo send (12:20) and the
  delete-and-add (12:24) were the app ending (crash reports 12:20:17 and
  12:24:22), not deliberate relaunches, and the "no echo" seen on the
  engine's fetch after them was partly the catch-up's doing. What that
  acceptance did demonstrate stands: three renames of the same clip then a
  force-quit and relaunch of the iPhone gave three meta records, a relaunch
  catch-up of 2 changed records with 0 files, no content record fetched, 0
  asset bytes delivered on either device; the new photo (3.44 MB) and the
  delete-and-add (1.33 MB) were each delivered and written once by the iPad.
  **Replacement behaviour, build 1854 (`22c89b3`) on device:** the manual
  post-send fetch is gone (C-135); the engine's own push-triggered fetch
  after a send covers the common case and the echo skip the rest. The same
  three checks: three renames (`F1`–`F3`) then force-quit and relaunch:
  catch-up 2 records, 0 files, the iPhone's asset bytes delivered unchanged;
  a new photo (7.62 MB, 1 upload) then force-quit and relaunch: catch-up 4
  records, 0 files, no echo bytes on the iPhone, the iPad's asset bytes up by
  exactly the photo; a replacement (3.44 MB, 1 upload, 2 deletions) then
  force-quit and relaunch: catch-up 3 records, 2 deletions, 0 files, the
  iPad's asset bytes up by exactly the file, one attachment, no duplicate.
  No crash report on either device after 14:20. The iPad's two own-write
  echoes were small records with 0 bytes. **Limitations:**
  after a relaunch the engine may re-deliver changes the catch-up already
  imported (idempotent; costs assets only for content records); the
  catch-up's zone token advances only when a catch-up runs, so each one
  re-reads what changed since the previous one (records only, files by
  hash); the transition left the legacy name/star fields on old content
  records (ignored once a meta record exists).
  Hands-on: agent ≈ 20 min investigation and design, ≈ 50 min code,
  ≈ 25 min tests, ≈ 30 min fixes during the device run (path rewrite, scope
  order), ≈ 35 min guiding and reading state files; ≈ 40 min waiting on
  builds and tests. Samuel: ≈ 70 min at the devices, ≈ 20 min waiting on
  the four builds.
  **Stage H, private profile: passed 2026-10-26; final build 1851
  (`0c455b6` plus the record commit).** Scope: name, location, primary
  instrument and avatar through the bound private journal, no Connected
  login. Already synced before: profile instruments (stage C); the stage B
  owner-store merge only copied location and avatar between scopes on one
  device. **Design.** Two fixed-name records in the Journal zone: `Profile`
  ("profile": `name`, `location`, the primary as the stage C instrument link
  `instrumentRef` + `instrumentName`, `userModifiedAt`) and `ProfileAvatar`
  ("profile-avatar": the derived 256 pt PNG as `file` with `fileHash`,
  clocked by the file's modification date, which the import also sets). A
  text edit queues only the Profile record, so it never carries or delivers
  the avatar. Clears are explicit ("" for a field; the avatar record saved
  with no asset and `fileHash ""`); the avatar record is never deleted, so a
  removal always has a clock. Change detection is a fingerprint scan as for
  saved Lists (the Profile row has no stamp attribute; location and avatar
  live outside Core Data): `ProfileStore.setLocation`, the avatar writers and
  a save touching Profile schedule one (3 s debounce, held while a Profile
  text field has focus), every activation runs one. A profile nobody has
  filled in (name and location empty) is never uploaded and a change to it
  is not an edit, so the app's automatic default primary instrument never
  beats an established profile. Conflicts: the existing rule, whole record,
  newer clock wins, ties to the server, displaced values in the conflict
  log. A profile that predates the build is sent WITHOUT a clock; two such
  profiles merge field by field (a blank never displaces a value; two values
  resolve to the longer, equal length by Unicode order), independent of
  arrival order, so both devices compute the same result and converge in one
  round; a displaced avatar is kept as a file with a Restore button in
  diagnostics (restoring is a clocked edit). Imports write the avatar byte
  for byte (a re-encode would change the hash and bounce it) through writers
  that set no Solo→Connected pending marker; `ProfileView` re-reads name,
  location, primary and avatar on the import notification so a stale screen
  is not written back on close, and values the sync put on screen schedule
  no directory write. Connected isolation: the only remote paths need a
  Connected identity (`ProfileMaintenancePolicy`, directory hydration); a
  SYNCTEST-only `ConnectedWriteWitness` counts every attempt at the four
  entry points (directory upsert, avatar-key patch, avatar upload, avatar
  delete) and diagnostics shows it. An erase resets the scan baseline to the
  empty profile (nothing erased is sent; anything typed before re-enable is
  a clocked edit). 10 unit tests (`SyncTestProfileTests`): the merge rule
  (deterministic, symmetric, displaced values), default profile never sent
  and an established one arriving (row created when absent), clocked edits
  and explicit clears, imported clears staying cleared, primary resolution
  by alias/name without duplicates, avatar by hash on its own record with
  text edits carrying none, verbatim avatar import with no Connected marker
  and clocked removal/conflicts, migration yielding to a real edit and two
  established profiles converging, no Connected write and the remote paths
  refusing without an identity, erase reset. 87 SyncTest tests green;
  Debug, Release and SyncTest build. **Device run (iPhone and iPad Sync
  Test installs, disposable values, state files read over the cable;
  builds 1848 → 1851):** (1) transition with two different established
  profiles (`H-Phone`/Bristol/avatar A/Oud vs `H-Pad`/no location/avatar
  B set later/Viola): both devices converged in one round to
  `H-phone · Bristol · Viola` and avatar B (newer file); the iPad logged
  "merged field by field" with "displaced: name (this device): H-Pad ·
  instrument (this device): Oud", the iPhone kept avatar A as a displaced
  copy with its Restore button. (2) Name, location and primary instrument
  edited in both directions, each one small record, instrument list without
  duplicates, all values intact after force-quit of both. (3) New avatar
  from the iPhone (1 upload, iPad delivered and showed it in Profile and on
  the home button), removal from the iPad (iPhone's gone, "none (removed)"
  on both, still gone after relaunch), set again (arrived once). (4) Name
  and location edits with avatar uploads and avatar bytes delivered
  unchanged on both devices. (5) Location cleared on the iPad: empty on the
  iPhone, still empty after relaunching both and reopening Profile. (6)
  iPad offline: name and location edited, app force-quit and reopened
  offline (values kept, "save Profile" in the outbox), one record sent on
  reconnect, both values on the iPhone. (7) Clocked conflict: iPad offline
  `H16-pad`, iPhone `H16-phone` ~2 min later, iPad online: `H16-phone` on
  both, iPad conflict "displaced: name (this device): H16-pad". (8)
  "Connected writes attempted" 0 on both devices throughout; Connected
  identity "no". (9) Existing journal, media and instruments intact.
  **Verified in tests only:** the merge rule's symmetry over every field
  combination, the erase reset, the policy refusal without an identity. On
  device the isolation evidence is the witness counter and the absence of a
  pending avatar marker; no real Connected identity was involved.
  **Defects found and fixed during the run:** (a) every post-send
  `fetchChanges()` from C-134 trapped inside CloudKit 3 s after a send with a
  file, seven of seven today including the two photo sends of the C-134
  acceptance on 1846 (the app relaunched each time; the acceptance's
  "relaunch" was partly that); 1849's deferral until no engine fetch was in
  flight did not help; removed in 1850, the echo skip stays (C-135). The
  manual Fetch now on an idle engine does not trap. (b) Profile commits
  locally on every 650 ms typing pause, so one name edit went up as five
  records with intermediate values logged as displaced on the other device,
  and an emptied name field (cleared before retyping, then a pause) went up
  as `name ""` and opened onboarding on both devices (the setup gate is "no
  name"); debounce 3 s in 1849, scan held while a Profile field has focus in
  1851, after which a typed name is one record (C-136). (c) A pending save
  dropped by an import stayed in the engine's own list and went up once more
  with the values just taken (one redundant record); fixed after the run,
  not device-verified. **Found, not fixed (production, not sync):** clearing
  the name in Profile sends a Debug or Release build to onboarding after the
  650 ms local commit, because the setup gate is evaluated live (C-137).
  **Measured:** the avatar PNG is 241 KB from the iPad and 1.0–2.7 MB from
  the iPhone (the 256 pt downscale renders at the screen scale), so avatar
  sends are not small; the engine re-delivered the iPad's own avatar record
  once (241 KB, skipped as an echo). **Limitations:** whole-record
  conflicts (a later edit of one field carries the other device's whole
  profile); the original full-size avatar is not synced, the other device
  re-crops from the 256 pt copy; a profile with only a primary instrument
  (no name or location) does not travel; the app's automatic primary default
  is a profile edit once the profile is established; an imported empty name
  opens onboarding on the receiving device by the app's existing gate.
  Hands-on: agent ≈ 35 min reading and design, ≈ 50 min code and tests,
  ≈ 50 min fixes and state-file analysis during the device run, ≈ 15 min
  records; ≈ 35 min waiting on builds and tests. Samuel: ≈ 60 min at the
  devices, ≈ 20 min waiting on the four builds and installs.
  **Stage H follow-up (Samuel's five items): passed 2026-10-26; final
  build 1856 (`26d9cd0`).** (1) *C-134 corrected* (text above and C-134's
  row) and the three checks repeated on 1854: renames, new media and a
  replacement, each followed by a force-quit and relaunch of the sender:
  no crash, the intended content on the receiver once, the sender's asset
  bytes delivered unchanged throughout. (2) *Primary instrument alone:* a
  tap in the instrument list is recorded as a choice (`profilePrimaryChosen`
  in the state file; an erase clears it) and from then on a primary change
  is an edit even with no name or location; a pre-existing primary-only
  profile goes up at first sight without a clock. The app's own default on a
  never-filled profile is still not an edit. Unit-tested (upload, record,
  import onto an empty device resolving by name without a duplicate row);
  on device a chosen primary travelled both ways with no duplicate. A bug
  the new test caught before any build: after an import whose primary
  resolved to this device's own row (`oud` arriving where `Oud` exists) the
  fingerprint recorded the record's spelling, so the next scan saw a phantom
  edit; the fingerprint now comes from what the device holds. (3) *C-137,
  production, separate commits `3e85cc6` and `dfa9361`:* the name is
  mandatory (set-up cannot finish without one), so `ProfileNameCommitPolicy`
  commits the stored name for an empty draft, the typed name otherwise;
  `save()` and the directory snapshot use it and the field shows the kept
  name again when an edit ends empty (a notice was tried and dropped: it
  never displayed, and the instant reappearance is preferred). The set-up
  gate is unchanged; its input can no longer read empty for an established
  person. Tests: `C137ProfileNameCommitTests` (clear, retype, relaunch as a
  fresh read; set-up still validates), plus a SyncTest test that the emptied
  field never reaches a record. On the iPhone (Sync Test install, the same
  production code): the name cleared and left for 5 s came straight back,
  no onboarding, the iPad unchanged, intact after a relaunch; cleared and
  retyped went up as one record. (4) *Connected isolation with an identity:*
  `SyncTestConnectedIsolationTests` arranges a valid-looking identity on
  the real `AuthManager` (Apple id, access token, backend id, Connected
  mode, a loopback base URL with a URLProtocol stub that records and fails
  every request): an imported profile and avatar leave no pending marker,
  the avatar promotion makes no request, the screen's hydration filter
  publishes nothing for the hydrated values, an unrelated session save and
  the location rewritten on close change none of that, and the member's
  own avatar edit still attempts its upload (one request to the avatars
  path, marker kept on failure). The screen itself is not mounted; its
  `onChange` wiring is represented by the pure filter it consults. Device
  coverage had no identity at all ("Connected writes attempted" 0 on both
  devices throughout, including after every step of this follow-up). (5)
  *Merge rule narrowed in wording, confirmed in code:* the longer-value
  tie-break is reachable only when neither side has a clock (the one-time
  meeting of two pre-existing profiles) and is an arbitrary tie-breaker,
  not a judgement of correctness; displaced values stay in the conflict
  log and a displaced avatar in a file. A test asserts a newer shorter
  value wins and an unclocked profile yields to any clocked record. Also
  closed: the redundant send after a lost conflict survived in one path
  (the conflict resolved by the relaunch catch-up before any engine existed;
  the engine then restored its own pending list and sent the record once
  more); an engine built from saved state now drops any pending change the
  outbox no longer holds (`JournalPendingReconcile`, pure, unit-tested); on
  device the iPad, force-quit offline with a pending name and reopened,
  logged "Dropped 1 pending change(s)…" and its records-sent count did not
  move. 94 SyncTest tests green (the C-137 tests also green under the Debug
  scheme); Debug, Release and SyncTest build. No crash report on either
  device since 14:20. **Limitations unchanged:** whole-record conflicts;
  the full-size avatar is not synced; iPhone avatar PNGs 1–2.7 MB (recorded,
  not optimised); an imported empty name cannot arise any more, but a
  deliberate change of the setup gate remains Samuel's call. Hands-on:
  agent ≈ 25 min reading and design, ≈ 55 min code and tests, ≈ 30 min
  fixes and state-file analysis during the device run, ≈ 15 min records;
  ≈ 40 min waiting on builds, tests and installs. Samuel: ≈ 35 min at the
  devices, ≈ 25 min waiting on the three builds and the iPhone reconnect.
  **Stage I, Scores library: passed 2026-10-27; final build 1862
  (`075d123`).** Scope (Samuel, 2026-10-26): the whole library,
  including documents no entry refers to: PDFs, titles, favourites, the
  cover-page field (exercised through diagnostics; no chooser screen
  exists), additions, deletions and the reading position. Scores stay in
  their UserDefaults index and `Documents/Scores` files; no move into Core
  Data. **Design.** Three records per item, named from its id: `Score`
  ("score-<id>": the PDF as `file` with `fileHash`, file name, page count,
  created date, the C-5 source id and the title at creation; written once,
  a library PDF never changes), `ScoreMeta` ("score-<id>-meta": title,
  favourite, cover page, `userModifiedAt`) and `ScorePosition`
  ("score-<id>-position": last viewed page with its own clock, so a page
  turn can never displace a rename under the whole-record rule). A rename,
  favourite or cover change queues the meta record alone (asset-free, by
  the stage F/G rules), so no unchanged PDF is uploaded or delivered.
  Change detection is a fingerprint scan (`JournalScoreSync`, the Lists and
  profile pattern): the store's write points call `JournalScoreMirror`; the
  engine scans 3 s after a metadata write; a reading position is saved
  locally on every page turn but shared only at an explicit boundary, the
  viewer's dismissal (`ScoreLibraryStore.viewerDidClose`) or the app going
  to the background (Samuel's clarification during the device run,
  2026-10-26: no idle publishing; build 1859 had a 10 s idle rule, and the
  iPad resumed on the page the iPhone was sitting on); every activation
  scans metadata, and positions once at the transition. The first scan is the transition: every item queued
  with its file, its metadata and position without a clock, so a real edit
  anywhere beats them. **Combining libraries:** union by id; ids and file
  names are UUIDs minted at import, so two libraries are disjoint and
  nothing is merged, whatever the titles or bytes; the same id (a restored
  copy) meets the existing rule: newer clock wins the whole meta record,
  ties (two unclocked copies) to the server, the displaced values in the
  conflict log; a differing file for the same id takes the server's and
  keeps the local one in `Application Support/SyncTest/DisplacedScores`
  by hash; a repeated import of the same id updates the one item. Imports
  write the file first, then the index entry through the store (no hook,
  so no loop); meta and position records arriving before their item are
  held (`awaitingScore`) and land with it. The catch-up fetches a Score's
  file only when the item or its file is missing here or the hash differs.
  **Reading position (approved behaviour):** opening a score reads the
  latest synced page; the open viewer holds the page it was opened with
  (`TimerScoreViewerRequest` is immutable, the restore runs once), so a
  remote page never moves someone's reading; the currently open score and
  the last-opened date stay device-local, so opening here opens nothing
  there; both devices reading the same score each keep their page and the
  later dismissal or backgrounding becomes the saved position; imported
  pages are clamped to the page count; a displaced page is counted, not
  logged as a conflict. Found on 1860: with the iPhone's viewer open on
  page 1, the iPad's pages 3 and 2 were written into the iPhone's saved
  page and the dismissal published 2; now the store knows which score's
  viewer is on screen (`openViewerID`), a remote position for it is
  recorded but not written, and the dismissal or backgrounding publishes
  the page on screen with a fresh clock even if unchanged (1861). Found on
  1861: backgrounding queued the position but the app was suspended before
  the engine sent it; the background handler now takes background time
  around the scan and a manual `sendChanges()` (1862). An item made here from its content record alone
  (title at creation) takes its first meta record quietly; two genuinely
  pre-existing copies still log the displaced values.
  **Journal attachments (C-138, both directions):** a library delete keeps
  a PDF any pdf attachment's stored path resolves to (production fix
  `b4ea8bf`, a dependency of this stage); the importer's remote attachment
  deletion now goes through the guarded `AttachmentStore.deleteAttachmentFile`,
  so an attachment deleted elsewhere never removes this device's library
  PDF; a remote library deletion uses the same keep rule. On the receiving
  device a PDF that is both a library item and an attachment is two
  files, so deleting either never affects the other; the PDF travels
  twice (once per record), accepted for the trial and recorded as a later
  optimisation. **Damaged index (C-139):** reported once, nothing sent, no
  deletion inferred, imports and remote deletions refused, bytes
  untouched. An erase resets the baseline (nothing erased is sent; a
  score added before re-enable is a clocked new item). Diagnostics
  section "Scores library (stage I)": items, exchanged, uploads, asset
  bytes delivered, records sent without a file, positions sent/displaced,
  held records, the newest score with a cover-page control, and a re-send.
  15 unit tests (`SyncTestScoreSyncTests`) plus 5 production
  (`C138ScoreLibraryTests`): transition and edits, cadences, union by id
  with equal titles and no duplicate on repeat, held records, the same id
  with different metadata (unclocked tie, newer local kept and resent,
  newer server applied, displaced values logged) and with a different
  file, damaged index (no send, no deletion, no overwrite), position
  clamp/newer/older with no conflict entry and no touch on metadata or
  the open score, deletions both ways with a referenced file kept, the
  importer's guarded removal, erase baseline, send conflict. 17 tests in `SyncTestScoreSyncTests` after the device
  run; 143 SyncTest tests green; Debug, Release and SyncTest build.
  **Device run (iPhone and iPad Sync Test installs, 2026-10-26 evening and
  2026-10-27, builds 1859 → 1862, both state files read over the cable
  after every step, deltas against the previous read; "asset bytes
  delivered" is what CloudKit handed the app, never network traffic):**
  (1) transition with differing fixtures made on 1856 (iPhone 3 items
  incl. a scan, a rename, a star and a page-2 position; iPad 2 items, one
  with the same title as an iPhone one): 3 and 2 files uploaded once,
  both libraries 5 items with both `I-Mozart` present, files open, no
  duplicate after relaunching both (one-time cost: each device's own
  records came back as own-write echoes after its first relaunch, 4.0 and
  9.9 MB delivered and skipped, 0 written). (2) Rename, favourite each
  way and the cover page from diagnostics: one `ScoreMeta` each, 0
  uploads, 0 asset bytes delivered either way; the cover thumbnail changed
  on both. (3) A 5 KB import and a 9.56 MB three-page scan each delivered
  and written once; a deletion applied as three record deletions and one
  item removed. (4) C-138 both ways: the attachment deleted on the iPad,
  the iPhone's library file still on disk (27,290 bytes, read over the
  cable) and the item opening; the library item deleted on the iPhone,
  the entry's PDF still opening on both devices. (5) Offline on the iPad:
  import, rename and star made in Airplane Mode, kept across an offline
  relaunch, sent on reconnect as 3 records with 1 upload, present once on
  the iPhone. (6) Reading position on 1862: iPad dismissed on page 3 →
  iPhone opened on 3; iPhone sat on page 1 with the viewer open while the
  iPad resumed on 3, moved to 2 and dismissed → the iPhone's viewer never
  moved; the iPhone dismissed on 1 → both reopened on 1; the iPad moved to
  2 and went to the background → "Background send finished", the iPhone
  opened on 2; no "Currently Open" card for a score opened only on the
  other device. (7) Three imports with a force-quit before the third was
  sent: the outbox held it, uploads +3 exactly, the iPad's relaunch
  catch-up fetched the three files once (45,314 bytes, their exact total),
  no duplicate after a further relaunch. (8) Erase on the iPad: outbox
  emptied, no deletion queued, the iPhone untouched; re-enable refetched
  the zone (journal and media included, several minutes) and the restored
  library equalled the iPhone's item by item: same 9 ids, favourites,
  cover pages and positions, each file written once. (9) Journal, media,
  profile and lists intact on both; Connected writes attempted 0; no crash
  on either device. **Defects found and fixed during the run:** (a) with
  the viewer open on page 1, the iPad's pages 3 and 2 were written into
  the iPhone's saved page and its dismissal published 2 (1861, see
  above); (b) backgrounding queued the position but the app was suspended
  before the send (1862, see above); (c) the first meta record for an
  item made from its content record was logged as a conflict (1861).
  Clarified by Samuel during the run: no idle publishing (1859 had a 10 s
  idle rule; 1860 removed it). **Measured costs, not faults:** the own-write
  echo after a relaunch or a fetch that follows a send re-delivers this
  device's own score files (C-134; up to 9.9 MB in one fetch here),
  skipped and never written; a re-enable after an erase refetches the
  whole zone with every file. Hands-on (estimated from the state-file
  timestamps; Samuel did not report times): agent ≈ 2 h 40 min design,
  code and tests, ≈ 1 h 40 min fixes during the device run, ≈ 1 h 30 min
  reading state files and guiding, ≈ 30 min records; ≈ 1 h 45 min waiting
  on builds, tests and installs. Samuel ≈ 2 h 25 min at the devices over
  the two days (fixture included), ≈ 50 min waiting on the four builds,
  the re-enable fetch and my reads.
  **Limitations:** whole-record conflicts on the meta record (a later
  edit of one field carries the other device's title, star and cover);
  a PDF held as both a library item and a journal attachment is uploaded
  and delivered once per record (later: cross-record reuse by hash); a
  scanned score embeds its page images and can be large, and C-120 applies
  to it in full: on a link too slow for CloudKit's per-operation timeout
  it stays pending, retried from the start each cycle, until the link
  improves, so a sufficiently large scan may not arrive at all while the
  connection stays poor (recorded; no size cap, no transfer work in this
  stage); the cover page has no chooser screen; a library item whose file
  is missing here is not sent; a remote deletion that arrives while the
  index is unreadable leaves the item here, and it is uploaded again once
  the index reads.
  **Stage J, settings, colours, recovery, mobile data, removal wording and
  the missing-score state: PASSED on device 2026-11-03; final build 1880
  (`31bb9e9`, the C-149 commit) plus this record's commit; built 2026-10-27,
  clarified 2026-10-28, device run 2026-10-28 and 2026-11-03 on builds 1867
  to 1880, commits `3de231a` … `31bb9e9` (seventeen, all unpushed).** Scope (Samuel, 2026-10-27): primary activity; Lists
  defaults, autofill choices and typed presets per (activity, instrument)
  context; the Journal Tint preference; consistent thread and instrument
  colours; a user-facing recovery view for displaced text; media over Wi-Fi
  by default with a per-device option; device-only removal wording; a
  visible unavailable state for a score whose file is missing. Tool
  visibility, layout and working settings (metronome, drone, tuner, tasks
  pad, strips, hints, insights range) stay per device, as do active timers,
  drafts and unfinished recordings. **Design.** (1) *Settings*: one small
  `Setting` record per choice ("setting-tintMode", "setting-primaryActivity":
  `value`, `userModifiedAt`), so a change to one never displaces the other;
  a custom primary activity travels as "custom:<name>" and resolves to the
  receiving device's spelling by normalised name. (2) *Lists contexts*: one
  `ListContext` record per (activity, instrument) context ("listctx-<hash>"
  of the activity reference and the instrument's NAME, never its local id,
  so the same context shares a record on both devices whatever the aliasing
  of stage C): default list id ("" = none), autofill flag (0/1, absent =
  never set), typed preset (JSON lines; a legacy `[String]` preset is
  carried in the typed shape), clock. On arrival the instrument name
  resolves to this device's row and the settings are written under its id;
  a record whose instrument is not here yet is held and lands with it.
  Explicit clears travel as values; absent fields carry no information;
  deletions are never inferred for contexts. (3) *Colours*: thread colours
  need no record: production's `Theme.ThreadTint.primeWeightedSlots`
  already rebuilds the thread map from usage whenever a thread view
  renders (rank by count, ties by name, slots handed out in rank order
  from the hero palette first; a label in the old map but not in the
  counts keeps a slot after the ranked ones), so on a single device a
  thread's colour already moves when its rank moves, and two devices with
  the same journal and the same ranking produce the same map in whatever
  order the entries arrived. The trade-off, stated rather than changed:
  while the journals merge, each device's ranking changes once, so a
  thread can change colour once on each device, then both agree and stay;
  a synced thread record would fight the usage rebuild (ping-pong). The
  tie-break is a locale-aware name comparison, so two devices in different
  languages could in principle rank a tie differently (both trial devices
  are en-GB); and production primes the one map from whichever screen
  last rendered (Journal: the whole journal; Insights: the sessions in
  the chosen range), a pre-existing quirk sync does not change. The instrument map is one
  `TintMap` record ("tint-instrument": label → slot) merged by UNION with
  the server's slot standing where both assign the same label, and a label
  only this device has that sits on a slot a server label holds moved to the
  next free colour before the sanitiser runs (device run 2026-10-28: Sitar
  and Tabla were both given slot 3 offline, and the sanitiser's name order
  had moved the FIRST upload's label; now only the later device's own new
  label moves, and when all four visible colours are taken two labels share
  one, as production already allows); removals are
  never sent (a label a device drops, its primary or a sanitiser move, is
  not a change), so existing assignments are kept wherever possible, a
  clash is settled once and both devices, running the same deterministic
  sanitiser, converge (unit-tested with the real sanitiser). No repeated
  sends: a map is queued only when it differs from the last exchanged map
  by an addition or a move AND its fingerprint differs from what is already
  queued; a sanitiser move after a merge is one further send, after which
  the exchanged map equals the local one. (4) *Change
  detection*: a fingerprint scan on the defaults-change notification
  (800 ms debounce, with the Lists scan), at activation and after imports;
  settings and contexts are clocked at the scan that finds the change. (5)
  *Recovery*: every conflict entry now carries readable fields ("Title
  (this device)": the value that lost), a subject and a restore handle;
  Profile → "Displaced by sync" lists unresolved entries with Copy and,
  for session title/notes, attachment names, profile name/location, score
  titles and the displaced avatar, Restore, which is a NEW edit through the
  app's own writers (clocked now, wins everywhere); Dismiss removes an
  entry; no version history. (6) *Media over mobile data* (C-141). The
  rule (Samuel, 2026-10-28): option OFF → media waits on mobile data and on
  a personal hotspot (`isExpensive`), "Media waiting for Wi-Fi"; option ON
  → both carry media; Low Data Mode (`isConstrained`, which iOS lets the
  person set per Wi-Fi network as well as for mobile data) pauses media
  whatever the option says, "Media paused by Low Data Mode", because
  allowing mobile data never overrides the person's own system-wide
  request; ordinary Wi-Fi and wired links carry media whatever the option;
  text, settings, metadata and deletions sync on any link. While media is
  held, outgoing records that would carry a file stay in the outbox, and
  the app's asset-free delta catch-up holds by name each record whose
  file it needs ("n to receive"); when the hold lifts those are fetched
  with their files and the held uploads go. **The engine never fetches
  (C-149, 2026-11-03).** `CKSyncEngine` fetches every asset with its
  record and cannot leave files out; the first design rebuilt it without
  automatic sync only while media was held, and each return to automatic
  sync then re-fetched, with files, everything changed meanwhile (104 MB
  on mobile data at 12:44 on 2026-11-03, own uploads echoed back on both
  devices). Now the engine is built with automatic sync off always and
  only sends; the app's records-only catch-up, with its own zone token,
  is the only fetch: on activation (the whole zone, records only, when
  there is no token yet, which marks the first complete fetch that
  ownership adoption waits on), on every silent push (the app's own
  `CKDatabaseSubscription` "etudes-journal-app-wake" and the engine's,
  through `SyncTestAppDelegate`; `remote-notification` is in
  `Info-SyncTest.plist` only, the production `Info.plist` line added in
  `3de231a` was taken out again — ordinary builds have no CloudKit or push
  entitlement, no engine, no subscription and no
  `registerForRemoteNotifications`; `#if SYNCTEST` until 2026-11-04, since
  then compiled everywhere with the engine built, and push asked for, only
  once sync is turned on), on the
  foreground, on a 75 s poll while the app is active (pushes are Apple's
  and best effort: four sends took eight minutes to arrive by push on
  2026-11-03, C-147), and from the diagnostics; a file is fetched by name
  only where it is new here, never when the file held matches the
  server's hash. One catch-up runs at a time. A hold change rebuilds
  nothing: a change of reason is a status change, held → allowed releases
  what waited and asks for a send. Outgoing work is unchanged: a send is
  asked for 1.5 s after each queue and after each catch-up, which is also
  the retry for deferred sends. Recovery is defined in
  `JournalCatchUp.recovery(for:)`: a transient error waits for the next
  trigger; an expired zone token clears it and re-reads the whole zone
  records-only (the one unavoidable full fetch); a missing or deleted
  zone drops engine state and tokens and rebuilds fresh, the zone
  recreated on the next send. The account decision before every fetch,
  send and activation, `isCurrent` for engine events, and the dormant
  states (unlink, removal, account mismatch) are untouched. What the app
  enforces is which records it hands to CloudKit and which files it
  fetches; a transfer CloudKit has already begun finishes on its own
  schedule, mobile data included, and the app cannot pause or cancel it
  (C-148): a 132 MB upload begun on Wi-Fi at 12:04:57 survived the cut to
  mobile data and was on the server by 12:08:13 with no app counter
  showing any of it, so "Media over mobile data off" means no NEW file
  transfer starts on mobile data. A rebuilt engine (account transitions
  only, now) asks the server which files it already holds before its
  first batch, so such an upload is not sent again.
  (7) *Removal wording* (SYNCTEST): "Remove Études Data from This Device",
  confirm word REMOVE, and the confirmation says the private iCloud
  journal and other devices are unchanged, sync is turned off on this
  device and re-enabling can download the journal again; the Connected
  deletion keeps its backend behaviour and says it does not erase the
  private iCloud journal or copies on other devices. The binding is kept
  after removal; "delete everywhere" is not built (Samuel). (8) *Missing
  score file* (C-140, production): `ScoreLibraryStore.missingFileIDs`; the
  row says "Unavailable on this device — file missing", a tap explains and
  does not open, the entry is kept; the Profile sync rows count them; the
  scan records `scoresWithoutFile`; C-139 unchanged.
  **Reconciliation rules, for the record.** *Initial* (the first scan after
  the build, or the first time two existing devices meet): a pre-existing
  setting or list context goes up without a clock and two unclocked copies
  go to whichever reached the server first (the other device's values are
  listed as displaced, copy-only); the instrument map is the union with the
  first upload standing on a clash; nothing is deleted. *Later edits*: the
  newer clock wins the whole small record, ties go to the server, the
  displaced value is kept for recovery; a restoration is a new clocked edit.
  Unit tests: `SyncTestSettingsSyncTests` (14), `SyncTestTransferGateTests`
  (5), `C138ScoreLibraryTests` +1 (C-140). Totals reconciled 2026-10-28:
  stage I's "143" was the ten SyncTest suites plus `C138ScoreLibraryTests`,
  `C5ScoreAdoptionIdentityTests`, `SchemeConfigurationGuardTests` and
  `PDFScoreEffectOrderingTests` (30 production score tests); the first
  stage J count, "132", was the SyncTest suites plus `C138` only, so the
  drop was a narrower selection, not lost tests. The stage I selection
  plus the stage J suites and `StoreMigrationCompatibilityTests` is now
  165 tests green under the SyncTest configuration. The
  full-target run also shows seven order-dependent sharing tests
  (`JournalDeleteQueuedPublishTests`, `P6I02…`, `P6I03…`) that pass in
  isolation, as recorded under "Test hygiene".
  Final totals 2026-11-03 on `31bb9e9`: the same selection is 170 tests
  green under SyncTest (the five added: unsent-edit-only displacement for
  the profile and avatar, the catch-up serialiser and recovery map, the
  file-carrying types and the no-refetch rule); Debug and Release build.
  **Device run (iPhone "SD iPhone" and iPad, both Sync Test installs, iOS
  and iPadOS 27.0.1; 2026-10-28 on 1867–1870, 2026-11-03 on 1871–1880;
  evidence is each device's state file read over the cable, never a
  network counter):** *Section 1, settings* — Journal Tint and primary
  activity both ways, identical clocks on both state files; an explicit
  reset to the default travels; an offline edit sent once on reconnect;
  tool toggles stayed per device. Rule learnt: a device at a default
  sends nothing at the transition, so an explicit value beats a default.
  *Section 2, list contexts* — Viola held different ids on the two devices
  and shared one record; default list, autofill off and a typed preset
  both ways; an offline default change sent once; a Lute instrument and
  its context arriving together created the instrument first. *Section 3,
  colours* — two clashes: on the first the sanitiser moved the FIRST
  upload's label (fixed `0c82b23`: the later device's own new label
  relocates to the next free slot, the first upload stands); on the
  second both new labels wrapped to the shared fifth slot, maps identical
  on both, one send each, stable across relaunch; thread colours matched
  once primed from the same screen. *Section 4, recovery* — a conflicting
  notes edit, a profile name and a profile photo each displaced on the
  loser with Copy and Restore; each Restore went up as a new clocked edit
  and the other device applied it as a plain import. Found and fixed:
  the loser's ordinary later edit appeared on the WINNER's list with
  Restore (C-144, profile, avatar, settings, list contexts, score
  metadata: displaced only while this device's save is unsent); the same
  photo uploaded twice (C-145). *Section 5, mobile data* — step 3 held
  the iPad's photo, profile photo and score ("3 to receive") and the
  iPhone's own photo ("1 to send") while text, the score rename, the
  tint and a deletion crossed; released once each by the option (step 6)
  and by joining Wi-Fi (step 7), avatar byte counter up by exactly the
  two profile photos; the held state survived two relaunches (step 5);
  Low Data Mode paused media with the option on, on Wi-Fi (both devices,
  since iCloud syncs the network setting) and on mobile data, and
  released on Standard (step 8); the hotspot step was not exercised
  (Device A has no data plan; the rule is unit-tested and a real
  hotspot-flagged path on 2026-10-28 held and released correctly). Found
  and fixed in this section: the push wait (C-147), the in-flight upload
  resent by a rebuilt engine and fetched back on release (C-148), and the
  engine's own re-fetch of everything with files on each return to
  automatic sync (C-149, the mechanism change above). *Section 6,
  missing score file* — the item stayed listed as unavailable with the
  count at 1, took a rename from the iPhone while unavailable, and the
  iPhone's re-send restored exactly the missing file (203,871 bytes
  written); the re-send route uploads the whole library (19.7 MB), so
  C-150 proposes self-restore from the server. *Section 7, device-only
  removal* — the confirmation text as designed; after REMOVE three
  launches logged no fetch, send or subscription save, server knowledge
  and tokens cleared, the binding kept; Re-enable brought everything back
  once (160 records, 47 files). The onboarding name typed before
  re-enabling beat the cloud name by the newer-clock rule: **C-151,
  unresolved**, not accepted as user behaviour. *C-149 re-run on 1880
  (R1–R7, 14:00–14:32, about 45 minutes with the build):* pushes, the
  poll and the foreground each drove a catch-up; seven deletions arrived
  by poll and push; held downloads and uploads released once by the
  option and by Wi-Fi; offline work survived two relaunches and went up
  once; Low Data Mode paused and released; removal and re-enable as in
  section 7 with the first fetch app-driven. Counters over the whole
  re-run: the iPhone downloaded 6,314,487 bytes, exactly what the iPad
  sent, and the iPad 12,322,719 bytes, exactly what the iPhone sent; echo
  bytes and echo records 0 on both devices; every file fetched by name
  once. One unavoidable records-only read of the whole zone happened on
  the iPad at the 1880 launch (its zone token had never been established
  under the old mechanism; 0 files). Also seen: an offline notes edit on
  the iPhone displaced when the iPad added a photo to the SAME entry
  (whole-record rule, known), and the status says "Running" rather than
  "offline" in Airplane Mode (polish, not done). *Remaining limitations:*
  the whole-record rule for a session when one device edits text and the
  other adds media; the four-colour palette shares a slot from the fifth
  label on; thread colours primed per screen; an in-flight transfer is
  CloudKit's (C-148); the derived avatar is 256 points at screen scale
  (C-146); the re-send route for a missing score uploads the library
  (C-150); C-151 (fixed 2026-11-03, below); C-143 (Lists manager popover, production, iOS 27).
  **C-151 workflow, built 2026-11-03 (unit-tested; device verification is
  Samuel's call).** Two halves, SYNCTEST only. *Online restoration:* the
  set-up screen shows a card above the name field (`SyncTestRestoreCard`,
  rule `JournalRestoreOffer.decide`, pure): after a device-only removal,
  "Restore from iCloud" re-enables sync from there (the binding was kept),
  the first fetch fills the empty Profile row and links the primary
  instrument to it (the import now creates the row before it resolves the
  instrument), so the set-up gate closes by itself and the name step is
  skipped; a cloud name arriving while the screen is up replaces the field
  with a note; while the first fetch is pending the card says so and
  offers a retry after a failed catch-up; while sync is paused it names the
  reason; after a complete fetch with no cloud profile it says so. *Offline
  setup:* a profile edit found by the scan before this device's first
  complete fetch, while no cloud profile has reached it (narrowed
  2026-11-03: an edit after a cloud profile arrived through a rejected
  send is a real edit), is clocked but **provisional** (`profileStampProvisional`
  in the state file, shown on the diagnostics' Profile clock row): it
  merges as UNCLOCKED, so a clocked cloud profile wins the whole record
  and the typed name and instrument are on the Displaced by sync list with
  Restore (a new clocked edit, which wins everywhere); against an unclocked
  cloud profile (every pre-existing profile after the stage H transition,
  until edited) each cloud field that holds anything wins outright and the
  typed values fill only what the cloud lacks (corrected 2026-11-03: the
  first build used the established profiles' length tie-break here, so a
  longer typed name would have replaced the cloud name on both devices,
  listed as displaced but still overwritten; `SyncTestProfileTests` +1, the
  selection 181 tests green under SyncTest). The mark
  clears at every profile import and at the first complete fetch, where a
  typed clock stands if the cloud holds no profile (logged). The outgoing
  record still carries the clock, so a first device's typed profile is a
  real one. Unit tests: `SyncTestProfileTests` +2 (the device scenario of
  section 7 with "Temp" against "Name A", restore, the pure rule both
  ways; the online restore with the gate's two conditions and the offer's
  states). The selection is 172 tests green under SyncTest; Debug and
  Release build. **Device run PASSED 2026-11-03 on build 1883 (`c083bcd`
  plus the record commit and `e2f394c`'s files in the tree), iPad and
  iPhone "SD iPhone", both Sync Test installs; evidence is each state file
  read over the cable, in the notes folder under `c151-state`.** Step 0:
  the iPhone put "Name A" back (both devices held "Temp" from the
  afternoon's defect); the iPad took it by push. *Section A, online:* iPad
  removal 15:01:29; after relaunch the set-up card offered the restore and
  "Sync re-enabled for a removed local copy" 15:01:40 came from it; engine
  built fresh; "Profile record: server newer; applied → Name A"; first
  complete fetch 15:01:43 (161 records, 13 deletions, 47 files); no
  "Profile edited" line, outbox empty, no Displaced entry, both devices on
  the same profile clock (15:00:43, the iPhone's edit); the set-up screen
  closed by itself. *Section B, offline:* iPad removal 15:03:36; Airplane
  Mode; relaunch, offer tapped 15:04:08 (engine built, every send failed
  with CKError 3, network); "Temp" and "Piano" typed at 15:04:38 and
  15:04:43, both logged "(before the first complete fetch: provisional,
  yields to a cloud profile)"; on reconnect the first fetch 15:05:18
  applied "Name A" with "(typed before the first complete fetch:
  unclocked)", the typed profile was never sent (the 6 records sent after
  were the instrument, lists and list contexts), and the iPad holds one
  Displaced entry: Name (this device) "Temp", Instrument (this device)
  "Piano", unclocked, with Restore; the iPhone's profile is unchanged (same
  clock, same values). Seen, not a defect: the instrument "Piano" added at
  set-up travelled to the iPhone as an ordinary instrument record (stage
  C's rule; the profile's primary is what C-151 governs); and the status
  says "Running" while offline, the sends failing with CKError 3 (polish,
  already noted). Not exercised: Restore on the entry (section 4 of the
  stage J run covered a profile-name restore); the entry was left for
  Samuel. Commit note: `c083bcd` and `5db7b7e` also carry the storage-full
  session's then-uncommitted hunks in the shared engine, state, diagnostics
  and Profile-section files and its C-152 row; `e2f394c` completes them.
  **iCloud storage-full handling, built 2026-11-03 (C-152; simulated
  refusals only): PASSED on device 2026-11-03, build 1885 (`2812754`),
  iPhone "SD iPhone" and iPad Sync Test installs.** `CKSyncEngine` does not
  retry `quotaExceeded` and drops the change from its pending list; the
  outbox kept it but nothing re-queued it before the next activation, and
  every refusal was logged twice per attempt. Now: `JournalSendFailure`
  names what each failed save means; `JournalStorageFull` keeps one
  episode per full period in the state file, begun by the first refused
  record or zone save and logged once (later refusals counted in the
  diagnostics); the one send path waits for its cadence (2, 4, 8, then
  every 15 min after each refusal for a push or poll; a 2-minute floor for
  a change, the foreground, activation or a backgrounding; "Send now"
  ignores it), re-adds the whole outbox the engine dropped and sends once,
  in the builder's order; the episode ends on an accepted save (a deletion
  or zone save alone counts only when nothing waits), logged once;
  fetches, held media and the journal untouched. Profile: "Running ·
  iCloud storage full" and what waits; diagnostics: state, next attempt,
  episodes, and a 10-minute simulation that refuses every send locally
  exactly as a real refusal reaches the app (nothing sent to the server;
  in memory only). `SyncTestStorageFullTests` (8). The selection is 180
  tests green under SyncTest; Debug and Release build. Note: the C-151
  commits (`c083bcd`, `5db7b7e`) carried this work's engine, state file,
  diagnostics and Profile edits and the C-152 row from the shared
  checkout; the helper and test files landed with the storage-full commit.
  Device script: side-session notes, `storage-full-device-script.md`.
  **Step 0 before integration (focused review, 2026-11-03; C-153 to
  C-159): built and unit-verified 2026-11-03; device scenarios below.**
  The review (three read-only passes over the deleting paths, the catch-up
  token, pending work and displaced-text recovery; report in the
  side-session notes) found six defects in the data-loss category, all in
  `MOTIVO/SyncTest/`: B1 the catch-up applied an older server copy, or the
  device's own echoed write, over a newer local edit when no save was
  pending (C-153); B2 an accepted older send cleared a newer pending edit
  from the outbox and a kill then lost it (C-154); B3 import conflicts were
  decided from the import context's stale copy and recorded the stale text
  as displaced (C-155); B4 a history-processing run straddling a removal
  could queue the removal's own deletions for the next re-enable (C-156,
  suspected, guarded); B5 a fetch in flight re-imported the journal after a
  device-only removal (C-157); B6 a record whose file fetch failed was
  imported without its file and left behind the token (C-158). Of the
  eight hardening items H1–H5 are fixed (failed state-file writes and a
  rolled-back import save keep the zone token; a server win waits for its
  recovery entry to be on disk; a recovered removal leaves the profile and
  library unclocked; the zone save is queued after the reconcile) and
  H6–H8 deferred as noise and a bounded leak (C-159). Reproductions:
  `SyncTestStep0Tests` ran first against the unfixed code and failed on
  B1, B3 (with a retained registered object: "typed here" replaced by
  "other device", displaced text "v1"), B5, B6 and H2 exactly as the
  scenarios predicted; B4's race was not reproduced and stays suspected
  (its guard is tested through a hook between the read and the commit);
  B2's pure rule is tested. After the fixes the selection is 192 tests
  green under SyncTest (11 new); Debug and Release build. Three product
  decisions are set out as scenarios in the report (a cleared iCloud zone,
  what a lost session keeps, ownerless entries) and nothing here depends
  on them.
  **Device scenarios, build 1888 (`765d2ea`), iPhone "SD iPhone" and iPad
  Sync Test installs, 2026-11-03 19:22–19:40 (state files over the cable):**
  *(a) offline notes edit meets a photo added to the same entry* — order 1
  (iPhone edit newer): the deferred edit went up once on reconnect, the
  iPad imported it, no displaced entry on either device; order 2 (iPad
  photo newer): the whole-record rule applied, both photos on both devices,
  the iPhone listed "Notes (this device)" with exactly the typed text
  ("E / iPhone notes, order 2"), Restore went up as one record and the
  iPad applied it, entry resolved. Own-write echoes skipped on both devices
  after every send ("Own-write echo: n record(s) already held, skipped";
  iPhone echoes +4, iPad +3); bytes received equal to the other device's
  upload exactly (1,137,683 and 2,357,000). *(b) remove during a fetch* —
  two attempts: the iPad's fetch of a 132 MB video (19:32:37) and of an
  84 MB video (19:39:02) each completed before REMOVE could be reached
  (8 s and 24 s later), and the restore's first fetch (172 records,
  51 files) took 5 s, so the in-flight case is NOT reachable by hand on
  this Wi-Fi; both removals were clean (outbox empty, no deletion queued,
  server knowledge cleared), two relaunches each stayed paused with no
  fetch or send, "Restore from iCloud" on the set-up card brought the full
  journal back both times with the set-up screen closing by itself, and
  the iPhone's counters and log show no deletion applied. B5's guard and
  C-156's second guard therefore stand on the unit tests and the code
  reading; the removal and restore paths are device-verified. *(c) file
  fetch cut mid-catch-up* — not attempted: the same two-second fetches
  leave no window to cut; B6 stands on `testB6` (hold and refusal) and
  the stage J section 5 device evidence for the hold-and-release path it
  reuses. Hands-on: Samuel ≈ 20 min at the devices for (a) and (b) plus
  ≈ 10 min for the storage-full check earlier; agent ≈ 1 h 10 min for the
  review's fixes, tests and records, the rest waiting on builds.
  **Independent review of Step 0 (Codex, 2026-11-03) and its six items,
  C-160 to C-165: fixed and unit-verified 2026-11-03.** R1 a removal whose
  marker could not be saved went on deleting; R2 the lifecycle was checked
  once before the import sequence, not at each family or the token commit;
  R3 a record's change tag was recorded before the batch's save, so a
  rolled-back save made the retry skip it as an echo; R4 a re-created
  outbox entry reused revision zero, so an old acknowledgement settled a
  newer edit; R5 the rejected-send handler overwrote local text without a
  saved recovery entry; R6 a held download was released after the fetch,
  not after a durable import. Method: the seams the tests need (the
  catch-up's apply sequence and the media release's apply half as callable
  steps with a hook between families, a change-tag seam, a Bool from the
  removal entry point, a test-only current-user) were added first with no
  behaviour change, `SyncTestStep0ReviewTests` ran against them, then the
  fixes went in. **Genuine pre-fix reproductions: R2, R3, R5** (the later
  families and the first-fetch state applied after the removal; the retried
  record skipped as an echo; the local text overwritten). **R1, R4 and R6
  failed in that first run for test-setup reasons, not the defect** (an
  unstarted engine has no iCloud user, so its decisions refused anyway; the
  importer's queue is held weakly and the test had dropped it; the test's
  view context lacked the app's merge policy), so their pre-fix failure is
  not demonstrated here: R1 is source-traced (the old entry point called
  `goDormant(currentDecision())`, a no-op for an allowed account); R4's rule
  failure was reproduced by Codex in an isolated check; R6 is source-traced
  (every fetched name was removed from the hold). All six pass against the
  fixes through their calling paths. The six fixes: a refused removal
  stops transport and `LocalFactoryReset.perform` erases nothing and says
  so; every record family and the token commit check the generation at
  their own boundary, the synchronous ones under an import lock that the
  removal entry point also takes, the main-actor ones inside their
  main-actor step; known change tags and system fields are written after
  the batch's save (a copy the local side won over is still recorded at
  once, so the resend carries the server's tag); one persisted monotonic
  outbox sequence; the rejected-send handler keeps the edit queued when the
  recovery entry or the save fails; a hold is released only for a durably
  applied record; the knowledge is committed inside the importer's own
  `save()`, so a direct caller gets the same contract as a batch. Two
  pre-existing tests moved with the contract: `SyncTestMetadataTests`
  gained the save its scenario implied before reading the server's change
  tag, and `SyncTestReceiverTests` needed the in-batch meta knowledge the
  importer now keeps until the save. Tests: `SyncTestStep0ReviewTests` (6)
  plus `SyncTestStep0Tests` B2 rewritten to relative revision
  comparisons; the selection is 198 tests
  green under SyncTest; Debug and Release build. Not changed on device
  (no install); the import lock's interaction with a removal on the main
  thread is covered by `testR2` and by reading, not by a device run.
  *Device evidence (state files over the cable, 17:24–17:34):* with the
  simulation on, the iPhone's first refused send at 17:25:56 logged ONE
  episode line (3 saves refused, 3 waiting); three later bursts of edits
  (eight changes in all: five sessions, a Thought's photo with its meta
  record, two deletions) added no line; a change 2 min 4 s after the
  refusal was allowed one attempt (refused, counted as attempt 2, not
  logged); a foreground 50 s after that did nothing; a foreground 2 min
  50 s after it made attempt 3; Profile read "Running · iCloud storage
  full" with the waiting line. End simulation at 17:32:08; the foreground
  at 17:33:17 (past the 2-minute floor) sent for real: "Sent 6 record(s);
  1 media upload(s), 2,597,715 bytes" and "iCloud storage available again
  after 3 refused attempt(s)". Counters: iPhone `recordsSent` +6 (the six
  saves, once), `assetUploads` +1; iPad `recordsReceived` +6 in one push
  catch-up with the 2 deletions and 1 file, `assetBytesDownloaded` up by
  exactly the photo's 2,597,715 bytes, no held attachment (the session
  arrived with it), no duplicate. The iPad showed no episode. Not
  exercised: sections 4 (held media under the full state, mobile data)
  and 5 (zone refusal), both unit-covered only.
  **Independent review of Step 0, round 2 (Codex, 2026-11-03), four items,
  C-166 to C-169: fixed and unit-verified 2026-11-03.** R7 a replacement
  file whose copy failed still counted as an applied import (row applied,
  previous file removed, server hash recorded, download hold released);
  R8 instrument and custom rows were known before their save (C-162's
  gap, so a rolled-back save made the retry skip them); R9 the
  attachment-metadata branch of the rejected-send handler lacked C-164's
  guards (no recovery entry, save failure ignored, pending send dropped);
  R10 the deferred list, score and settings rejected-send handlers had no
  lifecycle check. Same method: the one seam needed (the three deferred
  handlers as one callable step carrying the generation it snapshots)
  went in first with no behaviour change; **all four are genuine pre-fix
  reproductions** — on `eb4cd55` the four tests failed through their
  calling paths exactly as the review predicted (17 assertion failures,
  none for set-up reasons) — and pass against the fixes. The fixes: media
  is put in place through a staging copy BEFORE the row is touched, and
  the previous file's removal and the new hash are committed only with
  the row's save (a failed copy changes nothing and the record is fetched
  again); instrument and custom rows use the after-save knowledge; the
  metadata branch mirrors the session/attachment contract (a migrated
  transition copy is simply superseded, as the catch-up does); the
  deferred handlers check the generation inside their apply step. R10's
  test drives the list branch; the score and settings branches share its
  guard and are source-traced. **Codex's check of `d0062cb` left three
  bounded cases, R11–R13 (C-166 extended, C-170), fixed and
  unit-verified 2026-11-03, each reproduced first on `d0062cb`:** R11 a
  copy failing in the ordinary catch-up let the batch complete and
  advance its token with no retry (the record is now held by name in
  `awaitingMedia`; a hold that cannot be written leaves the batch
  incomplete, so the token is kept); R12 a replacement at the row's own
  materialised path overwrote its bytes before the recovery entry and
  the save (the previous bytes are now moved beside the file, named by
  the hash they belong to, put back on a rolled-back save or a refused
  conflict, and removed only after the save; tested with the recovery
  write failing and with the database save failing); R13 the custom-row
  and Instrument branch of `resolveSendConflict` recorded the server copy
  as known, ignored a failed save and dropped the pending send (now
  known and settled only once the save is committed, so a resend
  meanwhile is rejected and resolved again). Tests:
  `SyncTestStep0ReviewTests` (13); the selection is 205 tests green under
  SyncTest; Debug and Release build. No device run.
  **Follow-ups before main-build integration (agreed 2026-11-03), both
  done:** the bounded C-151 workflow (device-verified on build 1883 except
  the unclocked-cloud-profile case, unit only by decision) and the iCloud
  storage-full handling and recovery (above; simulated quota failures only).
  **Main-build integration, sync OFF by default (2026-11-04; C-171 to
  C-173):** the 20 files under `MOTIVO/SyncTest/` compile in every
  configuration and the 45 `#if SYNCTEST` hooks in production code are
  gone; one compile-time fact remains, `JournalSyncCapability.buildSupportsSync`,
  true only for the isolated SyncTest configuration, which alone carries the
  container entitlement, the push entitlement and the `remote-notification`
  mode (its bundle id, entitlements, Info.plist and development container are
  unchanged; Debug and Release carry none of them). The switch is the state
  file: with none, `JournalSyncCoordinator.startIfNeeded` builds nothing — no
  state store, no engine (the only place a `CKContainer` is made), no push
  registration (now asked for only once an engine exists), and the metadata,
  profile and score mirrors at the app's write points are inert — so a person
  who never turns sync on, and App Review, see the app exactly as it was.
  Turning it on (Profile → "iCloud sync (trial)" toggle, or the set-up card
  "Turn on iCloud sync", offered before a name is asked for so a second
  device restores instead of typing a name that is then displaced) writes
  the file with the history token fast-forwarded to that moment (C-173: with
  no token the history is read from its beginning, deletions included) and
  builds the engine; off is the stage E unlink (journal kept, edits tracked,
  nothing moves); a device-only removal leaves the file, so the restore card
  and the interrupted-removal recovery work as before, and the erase bracket
  answers "nothing to bracket" with no store (C-171: it would have refused
  every ordinary erase). Persistent history tracking and the `app`
  transaction author are on for every build (a tracked store cannot go back,
  and the switch must work without a relaunch); with sync off nobody reads
  the history (it grows slowly; pruning is a later optimisation). The
  ownerless-entry filter and the removal wording follow "sync in use" at
  runtime (P3 stays open). The diagnostics screen and the two destructive
  diagnostics are `#if DEBUG`. Existing trial installs keep syncing (their
  files exist). Tests: `SyncOffByDefaultTests` runs in every configuration —
  a fresh install starts nothing and leaves no directory; local use with
  sync off (insert, edit, delete, every write-point hook, the erase bracket,
  a disable) changes nothing beyond the app's own history transactions; two
  source guards (only the engine makes a `CKContainer` or `CKSyncEngine`,
  only the coordinator builds an engine, push registration goes through the
  coordinator, one `#if SYNCTEST` left) and a configuration guard (Debug and
  Release use `MOTIVO.entitlements` and `Info.plist` with no iCloud, push or
  `remote-notification`; the trial entitlements name only the trial
  container) — and, under SyncTest, the switch write, the fast-forward (a
  row made and deleted before the switch is never read back), the next
  launch starting from the file, and off = unlink with the file kept. The
  selection (15 `SyncTest*` suites, `C138ScoreLibraryTests`,
  `SyncOffByDefaultTests`) is 180 tests green under SyncTest; Debug and
  Release build; the ordinary Debug `MOTIVOTests` run is 1,199 tests with
  the known order-dependent failures only (7 cases in
  `JournalDeleteQueuedPublishTests`, `P6I02…` and `P6I03…`, all green when
  their three suites run alone: 56 of 56). Tools for the trial, read-only on the device:
  `docs/sync-trial/compare_containers.py` (two container copies compared
  field by field: sessions, attachments and their order, instrument and
  directory names, profile row, file hashes, privacy map, chosen defaults),
  `load_container_copy.sh` and `pull_container_copy.sh` (file by file over
  the cable).
  **Populated upgrade trial, Device A (iPhone 16e "SD beta burner", Sync
  Test install, trial iCloud account; 2026-11-04 13:39–13:56; C-174):**
  fixture = the verified 2026-10-18 Études Dev container copy (112 sessions,
  83 attachments, 102 Documents files incl. 7 scores, 832 MB, the privacy
  map, four avatar files, its UserDefaults with 45 Connected/backend keys
  dropped and 594 kept; store pre-V11, no history tracking), loaded file by
  file into a never-launched install of build 1893 (111 files, every size
  checked; devicectl makes the missing directories). *In-place upgrade,
  sync off:* first open showed the journal at once (no set-up screen), 112
  entries, the profile, 8 instruments, the sync toggle OFF; photo, video,
  audio and PDF entries, Scores (7) and the Lists manager opened; force-quit
  and reopen the same. The Lists manager was empty: the fixture's lists are
  keyed by the Études Dev owner scope and the owner key had been cleared, so
  the ownerless device looks under "device" — they came back once ownership
  adoption ran (below). Container pull #1 compared with the fixture by
  `compare_containers.py`: **0 failures** — every session and attachment
  field, attachment order, instrument and directory names, profile row, all
  102 file hashes, the privacy map and the chosen defaults identical; the
  store now V11 with history tracking on and one empty, author-less
  transaction (the migration's touch); no `SyncTest` directory and no state
  file on disk (sync off leaves no trace). *Turning sync on:* 13:52:13 the
  switch written, bootstrap 278 records + 121 directory rows, the metadata
  migration (7 titles, 79 privacy choices, 3 page selections), the meta,
  profile, tint, instrument-colour, scores (7 with files) and list-context
  transitions each logged once; 13:52:14 first fetch (empty zone), owner
  adopted (`000703…`, no Connected service), 13 lists queued; **13:52:18 the
  app crashed** (C-174: CloudKit's precondition at the entry of
  `CKSyncEngine.sendChanges`, best read as a second send fired 1.5 s into
  the 760 MB first upload after the engine's own account-change event re-ran
  activation; symbolised against the 23G83 device symbols); 13:52:23 the
  relaunch rebuilt the engine from saved state and sent 250 + 89 records with
  79 + 4 media uploads, 763,335,211 bytes, by 13:52:34; the next catch-up
  echo-skipped the device's own 295 records; outbox 0, conflicts 0, 339
  records known. Two relaunches: every counter delta 0, nothing re-sent or
  re-imported. Container pull #2 compared with the fixture: **0 failures, 2
  notes** — no edit stamps (`userModifiedAt` 0 of 112) and the 7 titles moved
  from the title store onto `displayName`, each equal to the store's entry.
  The fix (`JournalSendGate`, one send in flight) went into build 1894.
  **Receiver, iPad Pro 11" M4 (fresh Sync Test install, same trial account;
  14:08–14:12; C-175, C-176):** build 1894's set-up screen showed no "Turn
  on iCloud sync" card (C-175: the card started empty and SwiftUI never ran
  its appear-time decision; reproduced on the simulator, fixed in 1895 and
  verified there); on 1895 the card appeared, "Turn on iCloud sync" with no
  name typed: 14:08:20 switch written, bootstrap 0, engine built, first
  fetch; 14:12:02 one pass imported 339 records and 91 files
  (763,335,211 bytes, exactly Device A's upload), created the 8 instruments,
  merged the profile field by field (no clock on either side), applied the
  avatar, 7 scores with files and reading positions, 9 settings and 13
  lists; first complete fetch finished, owner adopted (`000703…`), the
  set-up screen closed by itself; outbox 0, nothing held, conflicts 0. After
  adoption it re-sent its 13 lists and 7 list-context settings unclocked
  (24 records, the stage J transition on a new owner scope); Device A
  reads them as "same values". Container pull #3 compared with the fixture
  as a receiver: **0 failures** — every session and attachment field,
  attachment order, instrument and directory names, profile row, all 83
  attachment files and 7 scores identical by content (materialised as
  `<id>.<ext>`, by design), the privacy choices of every existing
  attachment, the 7 score-library items, the 3 live page selections, the 13
  lists under the owner scope identical. Not synced, by design or gap: the
  fixture's one Connected ensemble; stale privacy, page and title entries
  for attachments that no longer exist (763, 28 and 30). Hands-on: the
  entries, scores, lists and profile checked on the iPad; **one difference
  found: an audio entry Device A titles "Little fugue in A minor" showed its
  UUID** — 13 of the fixture's recordings predate the title store and carry
  their typed name only as the file name, which the sync does not carry
  (C-176: fixed in 1896 by a one-off pass that moves such a stem onto
  `displayName`). *On 1896 (14:28):* Device A's launch ran the pass once
  ("File-name titles: 10 recording(s)…", the other 3 named files already
  had stored titles), sent 10 records; the iPad imported them by push 6 s
  later and its store and title store hold all 13 titles (checked over the
  cable); the open journal screen showed the new title only after a
  relaunch (C-177, carried: an imported title does not refresh an open
  screen). Relaunches on both: counters unchanged apart from those records;
  conflicts 0 throughout. *Pair (14:31–14:33):* a Thought with a photo on
  Device A went up as 3 records and one 12,672,323-byte upload and the iPad
  imported the 3 records with the file; the iPad's notes edit went up as 1
  record and Device A imported it a second later; a Thought made on the iPad
  by mistake and deleted went up and netted out (Device A never saw it);
  own-write echoes skipped on both, outbox 0, conflicts 0. **Outcome:** the
  in-place upgrade of a real, populated, pre-V11 store and the first-time
  history tracking, transitions and bootstrap are device-verified field by
  field, as is a fresh receiver's cold import; four findings in the run
  (C-174 crash at first send, C-175 missing set-up card, C-176 file-named
  titles, C-177 screen refresh), three fixed and verified on device in the
  same run, one carried. Both installs now run 1896 with the fixture journal
  on the trial account (the new baseline); Device B's Sync Test was deleted
  for the run. Hands-on: Samuel ≈ 1 h 15 min across Parts 1–4 (incl. the
  iCloud account switch and three reinstalls); agent ≈ 3 h of which the
  three 800 MB container pulls and the upload/import waits were ≈ 40 min.
  **Independent review through `3158850` (Codex, 2026-11-04):** no new
  data-safety blocker; sync stays off by default and Debug and Release
  cannot enable it. Carried: the comparator's gaps (a receiver's missing
  media is a note, not a failure; avatar files and profile preferences are
  not covered), so "0 failures" alone is not enough for a future trial
  without the hands-on checks; C-174 is a plausible mitigation, not a
  verified root cause. Decided (Samuel, 2026-11-04): P3 stays as tested
  (ownerless entries visible only while sync is in use); ensembles stay
  outside the private sync, with Connected, and the wording says so; C-177
  fixed first, then the set-up card and Profile toggle wording (sync is
  optional, needs the same iCloud account, off keeps local data and stops
  transfers, what was uploaded stays in iCloud). **Both done 2026-11-04
  (`0d75ff1`, build 1898 on Device A and the iPad):** C-177 device-checked
  — a recording renamed "Am Fugue" on the iPad changed on Device A's open
  journal with no relaunch; the set-up card and the Profile toggle carry
  the agreed wording (and name ensembles as Connected's). Selection 182
  tests green; Debug and Release build.
  **TestFlight preparation (2026-11-04; C-178 to C-180) — built and tested:**
  (1) the comparator's gaps closed (C-178): a receiver's missing media fails,
  the avatar PNGs are compared by content, and location, name, primary
  instrument, Journal Tint, the instrument colour map, primary activity, the
  Lists contexts, favourites, saved Lists, the score index, recording titles
  and page selections are compared by meaning; self-tested on the trial's
  copies (copy2 upgraded: 0 failures; copy3 receiver: exactly the 10 C-176
  titles it genuinely lacked when pulled; a clone with one video and the
  avatars removed: fails on both). (2) The person-facing status (C-179):
  `JournalSyncStatusSummary`, pure from the state file and three facts the
  engine now publishes (the network path, the first fetch's progress, the
  last transient send failure): "Restoring from iCloud" with records → files
  → applying counts on the Status row and the set-up card; "Still to upload:
  n entries, m files (x MB) and k other changes"; "Offline" in plain words;
  "Waiting for Wi-Fi" / "Media paused by Low Data Mode" with the action;
  "Signed out of iCloud", "Linked to a different iCloud account" and "iCloud
  storage is full" with what to do; "Up to date" only when nothing waits.
  Engine rules unchanged; `SyncTestStatusSummaryTests` (8). (3) The
  container identifier per configuration (C-180): the build setting
  `ETUDES_CLOUDKIT_CONTAINER` → Info.plist `EtudesCloudKitContainer` →
  `JournalSyncCapability`; SyncTest sets the trial container (read back from
  the built bundle), Debug and Release unset; the guard test ties the
  setting to each configuration's entitlements, push and
  `remote-notification`, and checks what the running bundle resolved.
  Selection 190 tests green under SyncTest (16 `SyncTest*` suites,
  `C138ScoreLibraryTests`, `SyncOffByDefaultTests`; the source guard now
  asserts NO `#if SYNCTEST` is left in the app); Debug and Release build;
  ordinary Debug `MOTIVOTests` 1,199 tests with the known order-dependent
  failures only (the same 7 cases). **Prepared, waiting on
  Samuel (nothing applied):** `docs/sync-trial/production-configuration.md`
  — App ID `com.sdsongs.etudes` (iCloud/CloudKit with the NEW container
  `iCloud.com.sdsongs.etudes`, Push), the Release enablement as
  `docs/sync-trial/production-configuration.patch` (a Release-only
  `MOTIVO-Release.entitlements` with `aps-environment`, the container and
  CloudKit; `remote-notification` in `Info.plist`; the build setting in the
  Release configuration), the CloudKit schema (every record type and field
  the engine writes, listed; `cktool` export from the trial container →
  validate → import into the production container's Development
  environment → deploy to Production in the Console, with a check after
  each step), and the recommendation that Release's flag flips at the
  checkpoint by applying the patch in one commit, never before the schema
  is in Production. Privacy policy and terms: the replacement text for
  optional sync, device-only removal, the Connected deletion's split and
  ensembles staying outside is drafted beside the current text in
  `docs/sync-trial/policy-drafts-icloud-sync.md` (the Desktop drafts and
  the website still say journal data stays on the iPhone and that a
  Connected deletion erases it). The checkpoint itself: section D below.
  **Correction pass (2026-11-05, Codex's six findings on the preparation;
  C-181):** (1) "rollback at any time" withdrawn — withdrawing the
  capability after sync was used, then an erase, then restoring it would
  have sent the erase as cloud deletions; the erase bracket now opens the
  state store on a build that cannot sync, tested in every configuration
  (C-181). (2) The checkpoint script separates the purchase's fresh Sandbox
  tester from the Sign in with Apple identity (the device's Apple Account),
  and requires the backend user to be verified disposable before the
  Connected test and its deletion. (3) "Up to date" is never said after a
  failed or incomplete later check or while records are held for data
  that has not arrived; regression test added (C-179). (4) The comparator
  checks that each score's index entry names the right file by content and
  that an upgraded device's original avatar photo is untouched; both
  demonstrated false passes now fail (C-178). (5) A Release fixture with
  the preferences as `com.sdsongs.etudes.plist`, and the bundle and both
  plist arguments explicit in every cable and comparator command. (6) The
  configuration guard checks the running configuration by bundle id, so
  Debug stays disabled after Release enablement (C-180). Policy drafts:
  the deletion wording covers a person who turned sync on once and off
  since. C-174's root cause stays unverified. Selection 192 tests green
  under SyncTest; Debug and Release build; the ordinary Debug run is 1,200
  tests (the erase test runs there too) with the same 7 known
  order-dependent failures only.
  **Follow-up (2026-11-05, Codex's two remaining findings; C-182, C-183):**
  the set-up screen's restore card now decides "nothing" on any build that
  cannot sync (after an erase the remembered state is unlinked and would
  have been offered), and `reenable` guards the capability — the
  every-configuration erase test continues through the card's own decision
  path and the restore action: no engine, no push registration. The
  displayed status is refreshed on the catch-up's failure branch and on
  every exit of the import batch; a SyncTest test drives the real engine
  from "Up to date" through an incomplete import and a real failed
  CloudKit fetch, reading the status object. Selection 193 tests green
  under SyncTest; Debug and Release build; `SyncOffByDefaultTests` (6)
  green in Debug too. Carried: the engine-path status test needs a
  simulator with NO iCloud account signed in (its real catch-up must fail
  at CloudKit); and C-174's root cause remains unverified — the mitigation
  is defensive, and the preflight and checkpoint record a recurrence rather
  than explain it away.
  **Production cloud configuration done (Samuel, 2026-11-10; C-184):** App
  ID capabilities and the new container; the schema deployed to Production
  after a correction — the trial container's export lacked
  `Session.userInstrumentLabel`, `Session.userActivityLabel` and
  `Score.sourceAttachmentID` (Codex found them), because CloudKit's
  Development environment creates a field only when a non-nil value is
  saved and the trial journal never held one; the preparation document had
  wrongly called the trial schema complete. All three added as STRING. The
  Production export equals the corrected Development export byte for byte
  and `docs/sync-trial/check_schema.py` (new: the code's 15 record types and
  73 fields against an export) reports 0 gaps on it and exactly those three
  on the original. A Development-environment preflight cannot catch this
  kind of gap (fields appear just in time there), so the checker is the
  gate before any Production build sends.
  **Release preflight, Device A (iPhone 16e "SD beta burner", Études
  Release, development-signed, the production container's Development
  environment, Samuel's main iCloud account; 2026-11-10 14:51–15:35;
  C-185, C-186):** the enablement patch applied as `50135a5` (**build
  1906**). Before any device step: selection 193 green under SyncTest; the
  ordinary Debug run 1,200 tests with the 7 known failures only, its
  configuration guard passing in the Debug host with Release enabled; the
  built Debug bundle carries no container, the built Release bundle
  `iCloud.com.sdsongs.etudes` and `remote-notification`; the device build
  signed with `aps-environment`, the container and CloudKit under
  "iOS Team Provisioning Profile: com.sdsongs.etudes" (the proof the App ID
  step took). Device A's Études 1818 replaced (confirmed disposable; Device
  B untouched) and the Release fixture loaded into the never-launched
  install: 111 files, every size equal, 835,899,008 bytes, 54 s.
  *First open, attempt 1 — a test-setup failure (C-185):* no entries, no
  avatar and an age-range prompt. A Connected sign-in from September
  (Apple user `001325…`, backend user `F0BA3610…`, Samuel's second Apple
  ID) had survived the app's deletion in the Keychain, so the journal
  filter hid the fixture's `000703…` entries; the data was intact (112
  sessions over the cable) and the publish queue empty. Release has no way
  to drop an owner key but the erase, and with the sign-in held the erase
  is Delete Account: Samuel chose to delete that test account (its
  revocation sheet would have presented his main Apple ID; cancelled, so
  revocation was not attempted and the deletion ran on the stored session,
  as designed). Reinstalled, fixture reloaded (111 files verified).
  *First open, attempt 2, sync off:* the journal at once, 112 entries, the
  profile and avatar, toggle off, no age prompt; over the cable no state
  file, no identity key, the age-gate result untouched. Container pull A
  compared with the fixture (`--role upgraded`, both plists explicit):
  **0 failures** — sessions, attachments and order, directories, the
  profile row, 102 file hashes, both avatar images and originals, the
  preferences; store V11 with history tracking.
  *Explicit enablement (15:19:02):* each transition logged once; the first
  fetch failed "zone does not exist" (a new container; see C-186); the
  engine's account-change event fired at 15:19:03, the moment that
  preceded C-174's trap in the trial, and nothing trapped; 250 records
  with 14 files (327,958,337 bytes) at 15:19:11 and 69 records with 69
  files (435,376,874 bytes) at 15:19:15 — 763,335,211 bytes, the trial's
  figure; the poll at 15:20:2x completed the first fetch (own records
  echo-skipped), the owner key was adopted and 21 more records (lists,
  their contexts) went up: 340 sent, 339 known, outbox 0, conflicts 0, no
  crash. **C-174 did not recur; its root cause remains unverified** (one
  clean run under the gate is not a reproduction of the absence).
  *Relaunches (15:22:16, 15:22:42):* "Up to date" at once; every counter
  delta 0. Container pull B compared with the fixture: **0 failures**, 10
  notes (17 titles moved onto `displayName`, one instrument colour from
  the union).
  *Status wording on the device:* "Up to date — Everything on this device
  is in iCloud" after the upload; **Offline** with what waits (Airplane
  Mode; a Thought queued 15:26:09, its saves deferred, sent 15:26:30);
  **Waiting for Wi-Fi** — "1 file (2.9 MB) to send. Text and settings
  still sync. Turn on Media over mobile data below to send and receive
  them now" (option off, Wi-Fi off, 4G signal: upload held 15:32:51, sent
  3 s after Wi-Fi returned); and the row left "Up to date" by itself when
  a later check failed (C-183 on a device). Two wording faults, C-186. An
  earlier step-7 attempt was void: the "Media over mobile data" option had
  been switched on on the device, so a 12.7 MB photo rightly went over 4G.
  End state: 349 records, 779,221,867 bytes sent, conflicts 0, no
  storage-full episode. (Every "bytes sent" figure in this record and the
  next is the app's counter: the sizes of the files in records the server
  acknowledged. It is not measured network traffic.) Evidence (two container copies, both comparison
  reports, the enablement timeline, state snapshots):
  `~/Library/Application Support/Claude/side-session-notes/local_6d93116d-9187-4503-8840-a388a10459a9/preflight-2026-11-10/`.
  Not exercised: Low Data Mode wording, a second device, anything on
  Production or TestFlight. **Carried to the checkpoint:** Device A now
  signs in with Apple as Samuel's MAIN identity, so the checkpoint's
  Connected part needs a disposable Apple Account decided first; and the
  script gains a "clear any earlier sign-in before the fixture" step.
  **Internal TestFlight checkpoint, parts 2 to 4 (Device A and the iPad,
  TestFlight build 1908 from commit `9dd52ff`, the Production environment,
  Samuel's main Apple Account; 2026-11-10 17:18–21:09; C-187 to C-189):**
  *The archive.* Built from a clean tree as `Etudes 1908 (9dd52ff)`. An App
  Store Connect export of it (TestFlight Internal Only, not uploaded) was
  read: bundle `com.sdsongs.etudes` 1.0 (1908), the one container
  `iCloud.com.sdsongs.etudes`, `icloud-container-environment` Production,
  `aps-environment` production, `get-task-allow` false, Cloud Managed
  Apple Distribution with the team's store profile, no StoreKit file.
  Samuel uploaded the same archive from Organizer, which signs its own
  export: the uploaded bytes themselves were not read.
  *Accounts.* Device A and the iPad show the same Apple Account in
  Settings, and both state files are bound to the same user record
  (`_cd4f590c…`) in the production container.
  *Part 2, the populated upgrade with sync off.* The preflight's install
  (sync on, Development) was deleted, never updated in place; build 1906
  reinstalled, the fixture loaded (111 files, 835,899,008 bytes, each by
  size) and opened once: journal, profile and avatar on screen, toggle
  off, no state file, no sign-in in the preferences, container copy
  against the fixture **0 failures**. TestFlight 1908 installed over it:
  the device reports 1908, all 102 media files are present by size, still
  no state file, the toggle still off.
  *Part 3, explicit enablement on Production.* On at about 20:17:54; the
  first fetch found no zone (the C-186 wording again: "Restoring from
  iCloud" with the raw text for 78 s); the account-change event fired and
  nothing trapped; 250 records by 20:18:04 and 89 more with all 83 media
  by 20:18:08 (339 records, 763,335,211 bytes); first complete fetch
  20:19:12; outbox 0, conflicts 0, no crash log. **What the figures do
  and do not show.** 763,335,211 is the sum of the sizes of the files in
  the records the server acknowledged; network traffic was not measured.
  All 83 media were acknowledged within about 5 s of the first batch (13 s
  in the preflight, 11 s in the 2026-11-04 trial after its relaunch). A
  hypothesis, not established: iCloud already held this content for the
  account, so little was transferred. Either way, no run so far has kept
  an upload active for minutes while further sends were asked for, so the
  one-send gate has not been shown under a sustained upload, and
  **C-174's root cause remains unverified**. A trial with media this
  account has never stored is prepared
  (`sustained-upload-trial-script.md`). Two relaunches: every counter
  unchanged.
  *Part 4, restoration on the iPad and edits both ways.* A deviation
  first (C-187): the fresh install asked for an age range on the set-up
  screen, because the iPad's Keychain still held a Connected sign-in to a
  backend user that no longer exists (`ab70e211…`: 0 users, 0 directory
  rows, read by Samuel; his real account is `0f33f6b8…`). Études was
  closed with the card unanswered; at the next launch the app had dropped
  the sign-in itself and the red button read "Remove Études Data from
  This Device". Restore from the set-up card 20:42:24 to 20:48:16 (5 min
  52 s): 339 records, 91 files, 763,335,211 bytes of files delivered to
  the app (the same figure as Device A's acknowledged sizes), nothing held, conflicts 0, one owner with a matching
  key, nothing sent back. Container copy against the fixture as a
  receiver: sessions, attachments, every media file by content, scores,
  lists, settings, profile and avatars equal; one flag, explained
  (C-189). On screen: the four media kinds, 7 scores, lists, the profile,
  8 instruments and the recording's title all right. Push works on
  Production: two reading positions from the iPad reached Device A in
  about 3 s each. A Thought with a photo from Device A (4,112,329 bytes,
  a real upload, 3 s) was on the iPad 2 s later with its file; the iPad's
  notes edit and a rename showed on Device A's open journal within 3 s
  (C-177 holds); the iPad's deletion was applied on Device A in 1 s. Two
  relaunches on both: "Up to date" at once, nothing re-sent.
  *Samuel's real Connected account* was read twice by Samuel: at
  20:41:48, which is 36 s before the restoration began (20:42:24) but
  about 8 minutes after the iPad's first launch with the dead sign-in
  held (about 20:33), and at 21:11:52, after the run. Every value was
  identical (name, location, no avatar key, the 8 instruments, 1 post,
  last sign-in 2026-10-16, and the same `auth.users.updated_at`,
  2026-11-10 15:31:21 UTC). So the row did not change between the two
  reads, which cover the restoration and the edits. That is weaker than
  "nothing wrote to it": a write of identical values would not show, the
  first launch precedes the baseline, and no API log was read. What
  stands beside it: neither test install held credentials for that
  account (Device A no sign-in at all; the iPad's was for a user that no
  longer exists). The 15:31 timestamp predates the iPad install by five
  hours and was not made by Device A; Samuel thinks he opened Études on
  Device B that day, which is the likely cause, not an established one.
  *Omitted or not exercised:* part 5 (blocked on a disposable identity;
  its old steps also relied on an `updated_at` column that
  `account_directory` does not have, replaced in the prepared script by
  row values, the avatar object and the write log); Low Data Mode
  wording; Offline and Waiting for Wi-Fi under TestFlight (seen in the
  preflight only); a sustained upload. C-186 and C-188 are carried as
  limitations of the internal trial. Evidence (the export's entitlements, two container copies and
  comparison reports, both timelines, state snapshots, the account
  reads):
  `~/Library/Application Support/Claude/side-session-notes/local_6d93116d-9187-4503-8840-a388a10459a9/testflight-2026-11-10/`.
  **Sustained-upload trial (Device A sender, the iPad receiver, TestFlight
  build 1912 from commit `f26de0a`, Production, Samuel's main Apple
  Account; 2026-11-11 13:37–14:21; C-190, C-191):** the first run with
  the send-gate observation, on media this account had never stored and
  an uplink capped at 2 Mbps (Network Link Conditioner on Device A).
  *Baseline:* both installs on 1912, every queue empty, the kept-request
  counter at 0; every figure below is a change from it.
  *Fresh media:* five videos recorded in Études with Airplane Mode on and
  Wi-Fi off (the sends were refused with CloudKit's network-unavailable
  error). Read from the state file before release: **5 files, 174,818,100
  bytes**, 15 records queued, nothing acknowledged. Floor at 2 Mbps: 699 s.
  *The upload was sustained.* Released at about 13:52:31; two minutes
  later nothing was acknowledged. It finished at 14:09:22, 16 min 51 s
  after release, across three sends.
  *Sends asked for during it were kept, 13 times, and none trapped.* The
  first send kept six requests (the app's own checks at 34.2, 111.6 and
  187.3 s; a notes edit at 207.6 s; a new Thought at 244.6 s; a return to
  the foreground at 284.9 s). Each is a line in the log with the time the
  send had been in flight and five attachment records still unsent.
  *Interruption one, a force-quit* after those: relaunch at 13:58:06
  rebuilt the engine from saved state, a new send began two seconds
  later with all 18 records still queued, and kept five more requests,
  among them another notes edit at 214.5 s.
  *Interruption two, the connection* after that: Airplane Mode with Wi-Fi
  off; the send failed with network-unavailable after 396.4 s in flight,
  the kept request ran once and failed the same way, every record stayed
  queued. After the connection returned the next send began at the next
  poll, about a minute later, not at once (C-186(c) again); it kept two
  more requests and was acknowledged after 200.2 s: **19 records, 5
  files, 174,818,100 bytes, each once**.
  *Receiver:* the iPad imported the 19 records and fetched the five files
  (174,818,100 bytes) by 14:09:52.
  *Content, from both containers pulled over the cable:* the five videos
  identical by SHA-256 and size, each present once on each device; 118
  sessions and 88 attachments on each, every id unique, the same sets
  (no duplicate journal items); outbox, waiting files and held records
  empty on both; conflicts 0. The comparator's two flags are explained
  and not losses: C-189, and C-191 (the stored colour map; Samuel
  compared the colours on screen and they match). Two relaunches on each
  device: "Up to date" at once and every counter unchanged. No crash log
  on either device.
  *What this does and does not show.* The one-send gate held while an
  upload stayed active for minutes and further sends were asked for,
  through two interruptions, on this build and these devices. **It does
  not establish C-174's root cause, which remains unverified**: the trap
  did not occur, so nothing was learned about why it once did. The last
  send's 200 s for 174.8 MB is quicker than the cap allows alone; the
  three sends together ran for about 15 minutes, so the likeliest reading
  is that iCloud kept the parts sent before each interruption. That is
  inferred from the timings, not measured. Evidence (both timelines, the
  full event logs, state snapshots, both container copies, the
  comparison):
  `~/Library/Application Support/Claude/side-session-notes/local_6d93116d-9187-4503-8840-a388a10459a9/upload-trial-2026-11-11/`.
  **Part 5, a Connected member with sync on (Device A and a dedicated
  simulator, development-signed Release build 1914 from `2e19e07`, the
  disposable Apple Account `contact@samuel-dixon.com`; 2026-11-11
  14:33–17:03; C-192 to C-194). Coverage: the production container's
  Development CloudKit environment only; no TestFlight build and nothing
  on Production CloudKit. The backend is the production Supabase project.**
  **Result: the run completed. An imported location reached the backend
  three times out of three; an imported avatar never did. A location
  typed by hand was undone by the app twice. Deletion removed only the
  disposable account, and its iCloud journal restored.**
  *Preparation, as corrected after Codex's review.* Device A held no
  Connected identity but its preferences named Samuel's `000703…` as the
  journal's owner in 26 places. Samuel ran the app's own "Remove Études
  Data from This Device" (log: "no deletions queued… the cloud journal is
  untouched"; the iPad's record counts did not move; afterwards no Apple
  identity in the preferences). Études was then deleted, Device A signed
  in to the disposable account, a fresh Sandbox Apple Account added, and
  a new simulator signed in to the same account. Backend before any
  sign-in: two users, Samuel's and a beta tester's.
  *Stage A, passed.* First open: set-up screen, no age card, no owner, no
  backend id, no state file. A Solo journal (four entries, a photo, an
  audio recording, "Alpha", an avatar) had no owner in the store before
  sync was turned on. Sync on: 10 records, bound to iCloud user
  `_ec5579ae…` (not the main account's), "Ownerless journal". **The
  simulator is a usable second device for this container:** it restored
  10 records and 3 files in about 5 s, stayed Solo, sent an edit that
  reached Device A in 1 s by push, and received one from Device A in 73 s
  at its poll (a simulator gets no push).
  *Stage B.* The first two tries at joining were refused by the adult
  gate as `unconfirmed_adult`. The cause was not C-113: the fresh Sandbox
  Apple Account's **Age Assurance** fixture was unset, and a
  development-signed build takes its age answer from there. With Revoke
  App Consent and the fixture set to 18+ confirmed, the join went through
  (the gate was not altered). Identity verified in full: one new user,
  **X = `fae6cdb8-4dc8-411c-ba8a-a79966b479ef`**, created 15:45:05, whose
  Apple `provider_id` and `sub` equal the id on the device,
  `001325.eec54efbacdd44f9b733754d3f136e2b.1755`, character for character;
  the journal's four entries adopted that owner and stayed listed on both
  devices. Calibration: a hand edit of the location and of the avatar
  showed in the database read (location, `avatar_version`, the object's
  etag, size and time) and in the write log filtered by the user, so both
  checks detect a write.
  *A control, and the first unexpected result (C-193).* Opening Profile
  on Device A with nothing pending and nothing typed put the old location
  back: the field showed "Alpha", not the "Alpha Two" typed eight minutes
  before, and the app wrote "Alpha" to the backend, the device and iCloud
  (PATCH at 15:58:26 in a burst that re-read the signed-in user and the
  membership binding).
  *Stage C, the measurement* (every read compared on its values, leaving
  out the read time and `entitled_until`, which Apple's renewals move):
  | | Backend location | Backend avatar object |
  |---|---|---|
  | B0, 16:04:11 | Alpha | 97,219 bytes, version 15:50:20 |
  | B1, import one ("Beta" and a photo), Profile closed | **Beta** | unchanged |
  | B2, then Profile opened, left, force-quit, reopened | Beta | unchanged |
  | B3, import two ("Delta" and a photo), Profile held open | **Delta** | unchanged |
  | B4, hand edits ("Gamma" typed, a new photo) | **Delta** | **changed** (90,520 bytes, version 16:18:32) |
  Device A received each import by push within a second or two and
  showed it, in place when Profile was open. The write log shows a PATCH
  to `account_directory` from X whenever an avatar import arrived, the
  app returned to the foreground or Profile was opened or left, each with
  a re-read of the signed-in user; no upload to the avatar bucket except
  the hand edits'. **So an imported location reaches the directory row
  (C-192), and an imported avatar does not.** At B4 the avatar edit held
  and the typed "Gamma" was replaced 15 s later by "Delta", the value in
  the device's local location slot (C-193 again).
  *Samuel's reading, recorded as his:* a Connected member's profile is
  one profile and is shared by design; the only privacy control is "Let
  other members find you". On that reading the location following the
  member is expected and the avatar staying behind is the inconsistency.
  The sync was built and unit-tested on the opposite rule (an import
  never publishes). The fields disagreed with each other either way.
  He decided the same day: one shared profile (the rerun record below).
  *Stage D.* Before deletion: Device A still held X exactly, its outbox
  was empty, and Device A, iCloud and the simulator agreed on "Delta" and
  the final avatar. Deviations: the script asked for "Gamma" to be there,
  which the app had undone; and Device A showed one displaced-photo entry
  (C-194). Samuel deleted the account at 16:26:34 (Apple asked for a
  sign-in first, naming the disposable account). After: no user X, no
  directory row, no avatar object, no posts; the user list is the two
  from the start, identical; **Samuel's own row identical to the
  reference in every column at every read of the run**. Device A: no
  backend id, no Apple identity, "no deletions queued… the cloud journal
  is untouched", the binding kept; the simulator's journal untouched.
  Restoration from the set-up card at 17:01:59: 12 records and 3 files in
  2 s, the same four entries by id as on the simulator, "Delta" and the
  final avatar, Solo, no age card and no sign-in prompt, outbox empty,
  conflicts 0.
  *Left as it is, on Samuel's word only:* Device A and the simulator on
  the disposable account with the small journal, sync on, Development
  environment; the Sandbox Apple Account. Evidence (state and preference
  snapshots at each step, every backend read as pasted):
  `~/Library/Application Support/Claude/side-session-notes/local_6d93116d-9187-4503-8840-a388a10459a9/part5-2026-11-11/`.
  **Part 5 rerun: one shared profile (C-192) and typed locations (C-193),
  2026-11-11 18:50–19:50, builds 1917 (`d2c9c32`) and 1918 (`27f799d`).**
  A policy change and its test, not a second verdict on the run above.
  *Decision (Samuel):* Études has one shared profile; a profile change
  arriving through iCloud, from a Solo device included, updates the same
  owner's Connected profile, location and avatar alike; a Solo device
  gains no Connected credentials and publishes nothing. Coverage as
  before: **Development CloudKit only** (development-signed Release on
  Device A, the simulator "Etudes Part 5", the disposable Apple Account);
  the production Supabase project. Script
  `part5-rerun-shared-profile-script.md`, same notes folder.
  *Identity.* Before: the two known users only. A fresh Sandbox purchaser.
  The join at 19:09:03 made exactly one new user, **X2 =
  `0d569065-a369-476a-83e8-ddb99a4466ac`**, whose Apple identity equals
  the one on the device character for character (`001325…1755`, the
  disposable account, as in the first run). Samuel's row was identical to
  its reference at the start, after the join and at the end.
  | Case | Device A | Backend row and avatar object |
  |---|---|---|
  | Solo, before the join (1917): simulator sets "Hotel" and a photo | received by push 18:54:26; avatar marked for publication; no backend id | no user exists |
  | Join (1917) | marker cleared | location **Hotel**; object uploaded 19:09:16 but **avatar_key NULL** (the finding below) |
  | M1, import with Profile closed (1918): "India" and a photo | applied 19:22:22 and 19:23:18, untouched | **India**; object 19:23:18, key set, version 19:23:23 |
  | M2, import with Profile open (1918): "Juliet" and a photo | both changed on the open screen, 19:36:03 and 19:36:12 | **Juliet**; object and version 19:36:13 |
  | M3, typed "Kilo" and a chosen photo on Device A (1918) | sent 19:41:28 and 19:41:47 | **Kilo**; object and version 19:41:42 |
  | M3 after background, reopening Profile, force-quit and relaunch | "Kilo" and the photo throughout (Samuel); both location keys "Kilo" | identical to the read before, in every value |
  | M4, three and a half idle minutes (19:44:40–19:48:14) | no counter changed on either device | identical again at 19:49:29 |
  *Found at the join, fixed in `27f799d`.* The Solo-held location was
  published and the photo was uploaded, but the row's `avatar_key` and
  `avatar_version` were NULL: the pending avatar is promoted before the
  first directory row exists, the key PATCH matched no row, PostgREST
  answered success and the marker was cleared. The patch must now return
  the row, and the first-row hydration promotes again once the row is
  published. **The join was not repeated on build 1918** (it needs another
  new user): on a device this fix has unit-test cover only. X2's key was
  set by the next avatar publish (M1).
  *No loop, and the same profile everywhere.* Device A sent nothing
  through iCloud after any import-driven publish (records sent stayed at
  26 through the join, M1 and M2; the two at M3 are the typed edit). The
  simulator received "Kilo" and the photo at 19:42:28. At the end both
  devices show "Kilo", and the avatar file is byte-identical in all four
  copies (identity and local copy on each; SHA-256 `b0fc173d76cdbd06…`).
  Conflicts 0 on Device A; the simulator's 1 is the first run's.
  No photo change arrived as a removal first in this run (C-194 stays
  open; its path is covered by unit test only).
  *Not covered:* Production CloudKit and TestFlight; two Connected devices
  with sync on (the loop guard between them rests on unit tests and the
  code); a Connected device with sync off changing the avatar, which a
  sync-on device did not pick up at this build (corrected in the pass
  below); the fixed join on a device (run in the pass below).
  *Left at the end of this run:* X2 in production (private posts on, 0
  posts, "let other members find you" off), Device A Connected as X2 on
  build 1918 and the simulator Solo; X2 was used again and then deleted by
  Samuel in the pass below. Evidence:
  `…/part5-rerun-2026-11-11/` in the same notes folder.
  **Avatar correction pass after Codex's review, 2026-11-11 20:40 to
  2026-11-12 12:00, builds 1920 (`d6543e9`) and 1922 (`62bc081`).** Three
  device checks, on verified disposable users only; coverage as before,
  **Development CloudKit only**. Plan, the guarded script and every read:
  `…/avatar-pass-2026-11-11/` in the same notes folder.
  *What changed (C-192, second pass).* The blanket "no read-back while sync
  is on" is replaced: a device records the version its own publication
  produced, follows only a newer one, treats a newer version showing the
  picture it already holds as an echo (nothing written), and applies a
  different picture or a removal at once with sync off and after it has
  stood two minutes with sync on. The pending-avatar marker changes under
  one lock. A waiting photo is attached whenever any write evidences the
  owner's row.
  *Second device.* The simulator cannot pass Apple's age check, so it
  cannot be Connected. By Samuel's decision the "other device" was the
  backend itself: he ran `backend_avatar_edit.sh`, which makes the app's
  own two writes in the app's order as the service role, guarded to the one
  disposable user. **Two physical Connected devices were not tested**; the
  pair is covered by `TwoConnectedPublishersTests`, a model on the app's
  own decision functions. The iPad was not switched; the age gate was not
  bypassed.
  | Check | Device A (sync on) | Backend afterwards |
  |---|---|---|
  | First launch on 1920, user X2: the standing photo | downloaded, measured as the picture it holds, version recorded; files unchanged, nothing sent | unchanged since 19:41 |
  | **Replacement** made on the backend 20:47:44 | relaunched 20:48:13; new picture written 20:50:21 (the two-minute wait); sent through iCloud once; simulator had it 20:51:15, byte-identical | version still 20:47:44: not published back |
  | **Removal** made on the backend 20:52:58 | relaunched 20:54:19; photo removed 20:56:29; sent once; simulator removed it 20:57:53 | key NULL, version still 20:52:58, no object |
  | **Fresh join**, build 1920, user X3 (21:12:46) | photo uploaded 21:13:02, key patch matched no row, marker kept | **failed**: row present, avatar_key NULL five and fifteen minutes later |
  | The same user after installing 1922 | attached at the launch, 21:29:21; publication recorded; nothing sent | key and version set |
  | **Fresh join**, build 1922, user X4 (2026-11-12 11:54:51) | no relaunch, no edit; marker cleared; version 11:55:05.496451 recorded | **passed**: key set, version 11:55:05.496451, object 11:55:05, 14 s after the account was created |
  *The failure on 1920 and its fix (`62bc081`).* The own row has three
  writers (the hydration snapshot, the Profile screen, set-up). `27f799d`
  promoted again only after the hydration's own publish; at that join the
  row was created by another writer and an idle app never retried. Now the
  one profile write announces an evidenced own row and the account attaches
  a waiting photo then.
  *Identities.* Each join used a fresh Sandbox purchaser and was verified
  before anything was measured: X3 `ce8b7689-…` and X4 `e56086bc-…`, each
  exactly one new user with the disposable address and Apple identity
  `001325…1755`. X2 and X3 were deleted by Samuel in the app (X3 while its
  membership was lapsed); the user list returned to the original two each
  time. Samuel's own row was identical to its reference at every read.
  *Not covered:* two physical Connected devices; a real second device
  making the backend change; Production CloudKit and TestFlight. *Limits
  of the design:* a real change reaches a sync-on device two minutes after
  the launch that first sees it; a replacement so close to the held
  picture that it measures the same (tolerance 6 of 255 on a 32 x 32
  rendering) is treated as an echo; each Connected device still publishes
  an imported change once. C-194 stays deferred.
  *Left as it is, on Samuel's word only:* **X4 exists in production**
  (photo attached, private posts on, 0 posts); Device A Connected as X4 on
  build 1922, the simulator Solo, both on the disposable account; four
  Sandbox Apple Accounts used.
  **Avatar safety, third pass after Codex's results review, 2026-11-12
  (`492da2f`). Automated tests only; no device was used, by instruction.
  The join evidence above stands as it was.**
  *A replacement delayed beyond the wait was a lasting deletion, two
  ways.* (a) A device whose iCloud is behind applied a published removal
  after the wait and clocked it "now", so the replacement, chosen earlier
  and delivered late, lost to it on every device. A change read back from
  the Connected profile is now clocked a millisecond after the state it
  displaces, so it loses to anything newer the journal brings. (b) A
  device with the journal's removal of the OLD photo waiting published it
  over the NEW photo another device had already published. A removal is
  now published only when the profile still shows the picture it removes
  (`AvatarRemovalGuard`, by a remembered rendering of the removed photo);
  otherwise it is withdrawn and the profile's photo comes to the device.
  *The read-back's check and write are one step* under the lock the
  sync's writers take, so an iCloud import lands before or after, never
  between. The Profile screen's own fill uses the same writer.
  *Found by the new overlap test: a deadlock present since `d6543e9`.* The
  avatar marker was a UserDefaults value written under that lock; its
  change notification waits for the main thread when posted from the
  sync's thread, and the main thread hung if it asked for the lock
  meanwhile. The marker is now a small file. **Builds 1920 and 1922 carry
  this hazard** (Device A and the simulator only; it did not occur in the
  runs above). Neither has been replaced.
  *Tests.* Six tests reproduced the two issues on `6c6006e` before the fix
  (log kept beside the evidence, `third-pass-reproduction-before-fix.log`).
  Full target on `492da2f`: 1,424 tests (SyncTest scheme), 1,231 (Debug),
  the seven known order-dependent failures; C-195 in one of three runs.
  *Limits that remain:* none of this pass ran on a device or with two
  real Connected devices; an OLDER PHOTO published late over a newer one
  (not a removal) can still be read back as a real replacement after the
  wait; a removal made by hand on a device whose profile shows a photo
  that device has not yet seen is withdrawn and has to be made again; the
  check before publishing a removal and the removal itself are two
  requests, milliseconds apart. C-194 stays deferred.
  **Avatar safety, fourth pass, 2026-11-12 (`16d6170`): an outdated
  removal against a newer publication. Automated tests only.** The last
  limit above was the fault: after a removal's check and before its
  deletion, another device could publish a new photo, and the removal
  then deleted that photo's image (it has one fixed name) and cleared its
  reference. Five tests reproduced it on `b33fdae`
  (`fourth-pass-reproduction-before-fix.log`). *The fix:* every write of
  the avatar reference is conditional on `avatar_version`, the stamp the
  server puts on each reference write, as a filter on the request, so the
  server checks and writes in one statement. A removal writes the
  reference first and deletes the image only once that write is
  accepted; a refused write deletes nothing and the device looks again.
  A publication reads the version before storing the image, and if its
  reference write is refused (a removal landed in between) it stores the
  image again. *This reverses C-33's order* (image first), which is what
  deleted the newer photo; a failed image delete now leaves an image with
  no reference until the device retries (the marker is kept), and account
  deletion sweeps the folder in any case (B-20). Full target: 1,431 tests
  (SyncTest scheme), 1,233 (Debug), the seven known failures.
  *What it cannot close:* the storage API has no conditional delete. If
  this device's reference write is accepted and its one delete request,
  already sent, reaches the server only after the other device has been
  refused, read again, stored again and written its reference, that
  image is deleted with its reference set. Closed by the next entry: an
  image name per upload, so a delete names exactly one image.
  **An avatar image name per upload, and B-48, 2026-11-12 (`4c8a4c1`
  server files, `a38a72b` app and tests). The server change was APPLIED
  TO PRODUCTION on 2026-11-12; the app change is in TestFlight build 1937
  (Internal Only) since 2026-11-13.** Each upload
  is stored as `users/<uid>/avatar-<32 hex>.jpg`, written once and never
  overwritten, and every delete names one image, so a delete that arrives
  late can only remove the old one. The old fixed name stays valid and is
  never written by this build. *What the device deletes* is decided by a
  record it keeps in a file (`AvatarWorkLedger`), after Codex's
  correction: the exact image a reference write of its own displaced,
  whoever stored it, once the server accepted that write; and its own
  uploads whose reference write can no longer be accepted or was never
  sent. An image whose reference write is pending, failed, or was made
  with its answer lost is never deleted: it stays on record until a read
  of the row shows a strictly later version and another reference. A
  delete that fails stays on record and is retried at the next
  publication, removal, or first read of the row after launch. *The
  record comes first* (final correction after Codex's review of the
  implementation, same day): no upload and no reference write is sent
  unless its record has been written to the file, and memory never holds
  more than the file. A failed write stops that attempt, and any retry,
  before the request; a record that exists and cannot be read stops
  everything and is not written over. Before this a failed write was
  ignored, a reference write could go out with only the upload on
  record, and the clean-up after a restart deleted that image while the
  request was pending. *B-48,*
  found while planning this: `avatar_key` was unchecked text and two
  service-role sweeps delete what it names; a CHECK now ties it to the
  row's own folder. *Server:* migration `20261112120000`, preflight,
  apply and policy-only rollback in `supabase/sql/` with
  `README-b48-avatar-names-deployment.md`. The rollback keeps the
  ownership constraint (Codex's second correction) and refuses while any
  per-upload image exists. **Order: server first** (a new build cannot
  publish a photo against the old INSERT policy). *Deployed 2026-11-12*
  after Codex's SQL review: Samuel ran the preflight (two directory
  rows, none nonconforming, policies as expected) and the apply (final
  row `applied | 2 | 1 | 0 | 1`). Before it, production was found on
  newer service versions than the rehearsal (storage v1.94.2, PostgREST
  v14.5; B-49), so both rehearsals were repeated on those versions at
  production's storage migration level, with the same results, and the
  snapshot was recaptured (`capture-schema.sh` had to be fixed first: it
  assumed JSON, which the CLI prints only for an agent). After the
  apply the recapture changed exactly the two policies and the
  constraint, and the fidelity gate is met. Older builds are unaffected.
  *Evidence before the apply, all local:* `supabase/tests/b48/rehearse.sh`, 78
  checks with real member sessions (guards, storage policies, the
  reference check, rollback); `p6-single-delete/e2e.sh`, 82 checks (both
  Edge Functions, unchanged, remove a referenced image and a second one
  in the folder, either form); the fidelity gate differs from the
  snapshot in exactly the two policies and the constraint. App: 101
  focused tests, among them the delayed delete outlasting another
  device's refused and repeated publication, for a removal and for a
  replacement, and the unanswered, lost-answer and late-arriving
  reference writes, and a record that cannot be written or read (those
  fail with the old fault put back: 25 assertions). Full target, run
  before the final correction: 1,453 tests (SyncTest scheme), 1,252
  (Debug), the seven known order-dependent failures and no other (the
  local Supabase stack was up, so the tests that need it ran). After it:
  the focused tests on both schemes, and the Release build.
  *Not covered:* guarantees hold between builds from this one on (an
  older build still overwrites the fixed name and writes without a
  condition); an older PHOTO published late over a newer one can still
  be read back as a replacement; an image left by a device that never
  runs again, or a fixed-name image an older build left unreferenced,
  stays until account deletion or expiry (decision D4); nothing ran on a
  device or against the hosted backend. First real use was at the
  internal TestFlight checkpoint (next entry).
  **Internal TestFlight checkpoint, build 1937 (`97bf739`): run
  2026-11-13 and passed, with one finding (C-198).** Samuel uploaded the
  archive as Internal Only. Two qualifications: part A ran on a
  development-signed build of the same commit, not the TestFlight binary;
  and C-197 (turning sync on on a device that already holds the journal)
  is still untested, so this does not show populated-device joining.
  *Part A, the avatar against production (Device A, disposable user X4,
  one Sandbox resubscription on its existing Sandbox account; the sheet
  said Sandbox):* a published photo left exactly one stored image, named
  `avatar-<32 hex>.jpg`, with the row's reference naming it and the old
  `avatar.jpg` gone; a replacement left one image under a new name, the
  previous one deleted, and the same name and version nearly four minutes
  later; a removal left the reference null and no image; the device's
  record held one name, then the next, then nothing. X4 was then deleted
  with the app's own Delete Account (backend id verified over the cable
  immediately before): user, row and per-upload image gone. Samuel's row
  and the other user were identical in every read.
  *Part B, sync between Device A and the iPad (TestFlight 1937,
  Production, Samuel's main Apple Account, neither signed in to
  Connected):* a populated sync-off install (build 1922 with the fixture)
  kept its journal and stayed off through the TestFlight upgrade, with no
  state file made; after Erase All Études Data on Device A alone, the
  restore card brought the journal back in 5 min 39 s (355 records, 96
  files) and both devices held the same 357 records, nothing queued, no
  conflicts; a Thought with a photo went to the iPad, and the iPad's edit
  and deletion came back in about 3 s each; two relaunches on each
  changed no counter. The photo took about a minute to arrive, all of it
  the 2.7 MB upload.
  *The finding:* after the restore Device A created and sent two
  instrument rows the journal in iCloud had never held (C-198).
  Evidence: `…/testflight-2026-11-12/` in the notes folder.
  **C-197 corrected in the app and run on two devices 2026-11-13** (Études
  Sync Test 1944 on Device A and the iPad, trial container, a new zone, so
  nothing in iCloud was deleted). The join behaved as predicted in every
  case; the record is in the C-197 row. It found one defect, C-199 (a
  starred attachment both devices hold is listed as displaced), corrected
  the same evening with tests and confirmed gone on a fresh join (build
  1946). The bounded C-197 review is closed (Codex, 2026-11-13). That
  fresh join then crashed 4 s after sync was turned on: C-174's trap
  again, this time with no overlapping send, and CloudKit's own assertion
  text names the cause (a CKSyncEngine call made from a task that started
  inside a delegate callback). Corrected the same evening (`f7d7eff`: those
  tasks are detached); the same join on build 1948 ran the same sequence
  and stayed up. C-198's backfill is left as it is.
  **Release archive prepared 2026-11-13, not uploaded: Etudes 1949
  (`12ed4d8`)**, `~/Library/Developer/Xcode/Archives/2026-11-13/`. Read from
  the archive's Info.plist: bundle `com.sdsongs.etudes`, container
  `iCloud.com.sdsongs.etudes`, commit `12ed4d8`, no trial-zone key so the
  zone is "Journal", no StoreKit file. The archive itself is
  development-signed, as Xcode archives are; **production signing and
  entitlements were verified from an App Store export of it** (made only
  for that, not uploaded): Apple Distribution, iCloud environment
  Production, production push, `get-task-allow` false, identical to build
  1937's. Tests at that code: 1492 (SyncTest scheme) and 1257 (Debug), the
  seven known failures only, with the off-by-default and scheme guards
  passing. **Codex closed the bounded C-174 and archive review 2026-11-13:
  no blocking issue; the qualification stands that one successful device
  repeat does not prove every timing-dependent crash is gone.**
  **Build 1949 on TestFlight, Internal Only: uploaded by Samuel
  2026-11-19, checked on Device A and the iPad 2026-11-20, passed.** The
  update from 1937 kept both journals and sync states; an entry with a
  photo made on Device A reached the iPad in 3 s, the iPad's edit and its
  deletion of that entry reached Device A in 1 s each; force-quit and
  reopen changed nothing; no crash report, nothing under Displaced by
  sync, and the two journals equivalent in content afterwards (118
  entries, 88 attachments each). Not exercised on this binary: turning
  sync on, so the first-merge paths and C-174's path rest on the Sync Test
  runs of 2026-11-13 and the tests. Evidence in the shared notes
  (`testflight-1949-2026-11-13/RESULTS.md`).
  **Sync implementation phase closed 2026-11-20** (Samuel, after Codex
  checked the build 1949 evidence: nothing further to correct, no further
  full trial). Completed reviews stay closed. **Closure is not approval to
  distribute more widely:** sync stays off by default and TestFlight stays
  Internal Only until Samuel decides otherwise. Kept for that decision:
  (1) *Profile and set-up changes after 1949.* Four commits (`16e297d`,
  `151859b`, `9570d7d`, `7257914`) shortened the sync copy, added a
  one-time confirmation with Cancel when sync is turned on, show
  "Displaced by sync" only when it has items, and moved the first-time
  sync offer to a link at the foot of set-up: approved by Samuel, seen on
  the simulator only, in no build. They get a short device check at the
  next Profile or set-up checkpoint (section B, the iPad item's
  "Checks"). The Displaced by sync screen's wording
  was left as it is. The app no longer says sync is optional or what stays
  in iCloud after it is turned off; only the policy draft does
  (`docs/sync-trial/policy-drafts-icloud-sync.md`).
  (2) *First-merge deletions.* An entry or attachment deleted elsewhere is
  kept, with Restore, when this device had not sent it. A score, a custom
  instrument or activity, or a profile instrument deleted elsewhere is
  removed with no copy (C-197).
  (3) *Unit tests only:* in C-197, keeping an entry before a first-merge
  deletion, two edits with no clock, the attachment-details Restore,
  cleared text and a preservation failure. Turning sync on has not been
  run on a TestFlight binary.
  (4) *C-174:* one device repeat stayed up after the fix, which does not
  prove a timing-dependent crash is gone.
  Unchanged and known: C-198's backfill (by decision); C-186's status
  wording; a never-synced device signed out of iCloud reads "Checking
  iCloud…", not "Signed out". The trial zone `JournalC197`, its fixture
  and Études Sync Test 1948 on Device A and the iPad belong to the
  personal-iCloud cleanup (section C), which is separate.
- Code slimming when next touched: unused `DirectoryWriteKind.generation` and
  `.creation`; the age-band code once the adult-only gate replaces it.
- Deprecation and warning sweeps.
- **Sampled cello drone** (agreed 2026-10-09; a good first update). A second
  drone sound beside the synth tone, driven by the same pitch, A4 reference
  and volume controls: a looped, crossfaded sampler in place of
  `DroneRenderKernel`, nearest recorded note retuned. Record it in-house, and
  get a short written release from the cellist. Recording spec: one note
  every 3 semitones from cello C2 upwards (about 13–15 files), 8–15 s
  steady sustain with the attack, no vibrato, tuned to A=440, WAV 48 kHz
  24-bit mono, dry or lightly roomy, matched levels, named like
  `cello_C2.wav`. Open: how to cover A5–A6, above the cello (recorded
  harmonics, or the option stops at the cello's range). Adds about 2–5 MB.
  New audio engine, so write a one-page scope first. Loop quality needs
  listening on a device. Copy mentions it only once it ships.
- **Additional manuscript pages** (after launch, decided 2026-11-20; about
  1 agent-week in the 2026-10-16 estimate). Launch has one page per sketch.
- **Left until after launch, by Samuel's decision 2026-12-13.** Not to be
  built before release:
  - A readable export of the journal or of one Thread.
  - A considered dark appearance. Light-only remains intentional.
  - Live Activities, a calendar view, and A–B playback looping, each only
    if people using the app ask for it.
- A suspended member lands in Solo with no explanation. Optional: a short
  "account suspended, contact support" message.
- Blocking is account-wide since B-51 (2026-12-13), so the old "block is
  per device" limitation is gone. Left over, cosmetic: the "reply to N
  commenters" count still includes a member who has blocked you, though
  the server refuses the reply to them.
- Test hygiene: 3–7 order-dependent "ownerless/signed-out" tests
  (`P6I02…`, `P6I03…`, `JournalDeleteQueuedPublishTests`) fail in full-suite
  runs at `5c77beb` and pass when run alone.
