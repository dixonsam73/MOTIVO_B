#!/usr/bin/env python3
"""Builds the published privacy policy and terms from one source:
Markdown copies for the repository and HTML pages for the website.
Usage: build_legal.py <repo docs/legal dir> <site dir>"""
import html, sys, os, re

DATE = "13 December 2026"

# Block kinds: ("h", text) section heading; ("sub", text) sub-heading;
# ("p", text); ("ul", [items]); ("table", (head1, head2), [(a, b), ...]).
# **bold** is allowed inside text.

PRIVACY = [
("h", "1. Who we are"),
("p", "Études is an iPhone and iPad app made by SD Songs Limited, a company registered in England and Wales (company number 10007714), registered office: c/o Fmtv.London, Adam House, 7–10 Adam Street, London, WC2N 6AA. We are the “controller” of the personal data described here. Contact us about anything in this policy at support@etudes.app."),
("h", "2. The short version"),
("ul", [
 "Études without Connected collects nothing. Your private journal, recordings, scores, lists and settings stay on your device, and nothing is sent to us. You need no account. If you choose to turn on iCloud sync, Études keeps a copy of your journal in your own iCloud account so that your other devices show the same journal; we cannot see it (section 3).",
 "Études Connected is an optional paid membership for sharing with other musicians, for adults aged 18 and over. Only what you choose to share is uploaded, and only people you approve can see it.",
 "We never sell your data, show you ads, or track you across other apps or websites. The app contains no advertising, analytics or tracking tools.",
 "You can delete your Connected account in the app at any time, even after your membership has ended.",
]),
("p", "**If you’re young, here’s what you need to know.** Études is your own private practice journal. Everything you write, record or save in it stays on your device, or, if you turn on iCloud sync, in your own iCloud account. We don’t collect anything from your private journal, we can’t see it, and nobody else can either. You don’t need an account to use it. Études Connected, the part for sharing with other musicians, is only for adults aged 18 and over."),
("h", "3. What stays on your device, and optional iCloud sync"),
("p", "Your journal, sessions, notes, Thoughts, recordings, photos, videos, scores, lists, tasks and settings are stored on your device. They are included in your normal device backups (iCloud or your computer), which Apple provides under its own terms. We cannot see any of it. Your membership ending, for any reason, never deletes any of it."),
("p", "iCloud sync is optional and off until you turn it on in Profile. When it is on, Études uploads your journal and its attachments, your scores, your profile name, location and photo, and your Études settings and lists to the private part of your own iCloud account, and brings them to your other devices signed in to the same iCloud account. This uses Apple’s iCloud under Apple’s terms and counts against your iCloud storage. We cannot read what is in your iCloud account, and your journal is not sent to us by iCloud sync. iCloud sync is not Études Connected and needs no membership: Connected is the paid sharing service described in section 4, and ensembles and the other Connected features are not part of this sync."),
("p", "Your profile is the one exception to keep in mind. You have a single profile. If you are a Connected member, your name, place, instruments and photo are also published to your Connected profile (section 4), which we hold and other members can see. So if you change one of them on a device that is not signed in to Connected, iCloud sync carries the change to your other devices, and a device that is signed in to Connected then publishes it to your Connected profile. If you are not a Connected member, your profile goes no further than your own iCloud account."),
("p", "Sync keeps your devices the same; it is not a backup. If you delete something on one device it is deleted on the others. Keep your normal device backup."),
("p", "Turning sync off keeps everything on that device and stops it sending and receiving. What was already uploaded stays in your iCloud account until it is removed: delete it from another device that still syncs, or remove the Études data from iCloud in your device’s Settings (Apple Account → iCloud → Manage Storage)."),
("p", "“Remove Études Data from This Device” (Profile) removes the journal from that device only; your iCloud copy and your other devices are unchanged, and you can restore the journal to that device later."),
("h", "4. What Connected collects"),
("table", ("What", "Details"), [
 ("Sign-in details", "When you join, Sign in with Apple gives us an account identifier and an email address. You can choose Apple’s “Hide My Email”, in which case we only see a relay address."),
 ("Your profile", "Your display name, and if you add them: a profile photo, your instruments, and a place (whatever you type, such as a town). Other Connected members can find you by name and see these details, unless you turn off Let other members find you in Profile. If you use iCloud sync, a change you make to these on any of your devices reaches your Connected profile (section 3)."),
 ("What you share", "Sessions you choose to share with followers: title, notes (unless you mark them private), activity details, and the recordings, photos and videos you choose to include. For a shared score, a preview image of it (the score itself stays on your device)."),
 ("Comments", "Comments you write, and replies, with who they are from and to. Comments are private between you and the post’s owner."),
 ("Files you send", "Recordings, photos, videos, scores (PDF) and lists you send to one of your approved followers, with the file name and when it was delivered and opened."),
 ("Connections", "Who you follow, who follows you, and follow requests."),
 ("Accounts you block", "The accounts you block, their saved display names, and when you block or unblock them. We keep this so that a block applies to your Connected account on all your devices. We don’t notify the other person that you blocked them, and they cannot view your block list. Blocking removes the follow in both directions, so neither of you sees what the other shares from then on, and it stops them asking to follow you or replying to you privately. It doesn’t hide your profile from member search, and it doesn’t remove comments or files that were already delivered."),
 ("Membership", "From Apple: your subscription’s identifiers, product, status and renewal or expiry dates. Apple handles payment; we never see your card or payment details."),
 ("Age", "When you join Études Connected, Apple tells us whether it has confirmed that you are 18 or over. We don’t receive your date of birth or how Apple checked. If Apple has confirmed it, we note on your Connected account that you are 18 or over, and your device remembers the answer so it doesn’t need to ask each time. If Apple hasn’t confirmed it, you can’t join Connected and we keep nothing about you; we only add one to an anonymous monthly count of refused joins and the reason (for example “not confirmed”), with no name, account or device. That count helps us check that children aren’t trying to use Connected."),
 ("Access checks", "A record, grouped by hour, of which parts of Connected your account used and whether your membership allowed it. We use it only to run membership access correctly."),
 ("Reports and support", "If you contact us or report something, your email and what you tell us. If someone reports your content, we look at the reported content, which can include a private comment or a file you sent."),
]),
("p", "**Your private journal.** Journal entries you haven’t shared, notes marked private, recordings and photos you haven’t included in shared content, your score library, tasks and personal settings are not sent to Études Connected. If you turn on iCloud sync, supported journal content and settings are stored in your own iCloud account to keep your devices in sync, as described in section 3. Your Connected profile is covered separately above."),
("h", "5. How sharing works"),
("ul", [
 "A new session is shared with your followers by default. You can turn Share off for any session, or make private the default in Profile → Default to Private Posts. Thoughts start private, and you can choose to share one.",
 "Only people you approve as followers can see what you share. There is no public feed.",
 "Turning Share off, or deleting a session, removes it from our servers.",
 "Anything someone has already saved to their own device, such as a score you sent them, is theirs, and we cannot reach it.",
]),
("h", "6. Why we use your data, and our legal basis"),
("table", ("Purpose", "Legal basis (UK GDPR)"), [
 ("Running Connected: your account, profile, sharing, comments, sends, connections and blocks", "Contract: it is the service you signed up for"),
 ("Checking your membership with Apple and controlling access to it", "Contract"),
 ("Checking you are 18 or over", "Legal obligation, and our legitimate interest in keeping Connected an adults-only service"),
 ("Keeping Connected safe: the text filter, handling reports, removing content and suspending accounts", "Legal obligation (Online Safety Act 2023), and our legitimate interest in protecting members from abuse, illegal content and fraud"),
 ("Reporting child sexual abuse and exploitation to the National Crime Agency, and keeping what the law requires", "Legal obligation"),
 ("Answering your emails and requests", "Our legitimate interest in responding to you and running support, or legal obligation for data-protection requests"),
]),
("p", "Where we rely on legitimate interests, we have weighed them against your rights and kept only what those purposes need. You can object to this use at any time by emailing us, and we will stop unless we have a compelling reason or the law requires us to continue."),
("h", "7. Who we share it with"),
("ul", [
 "Supabase hosts Connected’s data for us, as our processor, in the European Union (AWS Frankfurt). Where Supabase or its providers access data from outside the UK or EU, for example for support, this is covered by the safeguards UK law requires, in Supabase’s data processing agreement.",
 "Apple provides Sign in with Apple and handles subscriptions and payment, under Apple’s own privacy policy. If you turn on iCloud sync, Apple also stores your synced journal in your own iCloud account, under Apple’s terms (section 3).",
 "The authorities when the law requires it, including reports to the National Crime Agency and responding to the police.",
]),
("p", "Nobody else. We don’t sell data or share it with advertisers or data brokers."),
("h", "8. How long we keep it"),
("table", ("Data", "How long"), [
 ("Your account and profile, connections, membership and access-check records", "Until you delete your account. You can do that in the app at any time, with or without an active membership."),
 ("Accounts you block", "Until you delete your account, or the other person deletes theirs. If you unblock someone, we keep a note that you did, so that a device you haven’t used for a while can’t put the block back."),
 ("What you have shared, your comments and files you sent", "Until you delete them, unshare them or delete your account. If your membership ends, they are hidden from everyone at once and deleted 60 days later, unless you rejoin in that time, in which case everything returns. Your profile stays in place so that other members’ existing conversations with you still show your name."),
 ("Backups made by our hosting provider", "Our hosting provider may keep backups for up to 7 days, after which they are overwritten."),
 ("Emails to support, and reports", "As long as needed to deal with them, then no more than 2 years."),
 ("Content reported to the National Crime Agency", "One year, and the report reference for five years, as the law requires."),
]),
("p", "When the law requires us to keep something: the periods above, and deleting your account, do not apply to content or data we are legally required to preserve. In particular, if content is reported to the National Crime Agency as suspected child sexual abuse or exploitation, we keep it and the related account information for as long as the law requires, securely and only for that purpose, even if the account is deleted."),
("h", "9. Deleting your account"),
("p", "Profile → Delete Account removes your Connected account and your posts, comments you wrote and files you sent, even if a follower still has them in their inbox. It does not delete comments other people wrote to you, or anything someone has already saved to their own device. It never requires an active membership. It also erases all Études data on that device, including your journal, as the button says, so keep a copy of anything you want first. If you have previously turned on iCloud sync, whether or not it is on now, the copy of your journal in your own iCloud account is not deleted by this: it stays for your other devices, or for restoring later, until you remove it yourself (section 3). The only exception to deletion is data we must keep by law (see section 8)."),
("h", "10. Your rights"),
("p", "You can ask for a copy of your data, to correct it, to delete it, to restrict or object to how we use it, or to receive it in a portable form. Email support@etudes.app; we will reply within one month. You can correct your profile and delete your account yourself in the app. If you are unhappy with how we handle your data, you can complain to the Information Commissioner’s Office (ico.org.uk), but please contact us first so we can try to help."),
("h", "11. Children"),
("p", "Études Connected is only for people aged 18 and over. When you use Études without Connected, we collect nothing from anyone. If you believe a child has joined Connected, contact us and we will remove the account."),
("h", "12. Changes and governing law"),
("p", "If we change this policy we will update the date above, and tell you in the app if the change is significant. This policy is governed by the law of England and Wales. If you live in Scotland or Northern Ireland, you keep the protections of your local law."),
]

TERMS = [
("h", "1. About these terms"),
("p", "These terms apply when you use Études, the iPhone and iPad app made by SD Songs Limited, a company registered in England and Wales (company number 10007714), registered office: c/o Fmtv.London, Adam House, 7–10 Adam Street, London, WC2N 6AA (“we”, “us”). Contact us at support@etudes.app."),
("p", "Your licence to use the app itself is Apple’s Standard Licensed Application End User License Agreement (apple.com/legal/internet-services/itunes/dev/stdeula). These terms add to it and cover Études Connected, subscriptions, what you share, and safety. Our Privacy Policy (etudes.app/privacy) explains how we handle your data. By using Études you agree to these terms."),
("h", "2. Études and Études Connected"),
("ul", [
 "Études is a private practice journal. It needs no account, everything stays on your device unless you turn on the optional iCloud sync, and anyone may use it.",
 "iCloud sync is optional and off until you turn it on. When it is on, Études stores a copy of your journal, attachments, scores, profile and settings in your own iCloud account and keeps your devices the same. It uses Apple’s iCloud under Apple’s terms and your iCloud storage. It is not a backup: a deletion on one device is a deletion on all of them, and you remain responsible for backing up your device. We cannot see, recover or restore anything you store in iCloud. Turning sync off keeps what is on the device and stops transfers; what was uploaded stays in your iCloud account until you remove it. iCloud sync is separate from Études Connected and needs no membership; ensembles and other Connected features are not part of it. If you are a Connected member, a change to your profile made on any of your devices is also published to your Connected profile.",
 "Études Connected is an optional paid membership for sharing sessions, comments and files with other musicians you approve. You must be 18 or over to join or use Connected.",
]),
("h", "3. Your Connected account"),
("p", "You join Connected with Sign in with Apple. Your account is for you alone. Keep your Apple Account secure, as anyone who can use it can use your Connected account. Please use a display name and profile details that are honest and not misleading, and do not pretend to be someone else."),
("h", "4. Membership and payment"),
("ul", [
 "Connected is an auto-renewing subscription, bought and managed through the App Store. Apple takes payment and handles billing. We never see your payment details. The price and renewal period are shown in the app before you buy.",
 "Your subscription renews automatically unless you turn off auto-renewal at least 24 hours before the end of the current period. Manage or cancel it in your device’s Settings → your name → Subscriptions. Cancelling stops future renewals; you keep Connected until the end of the period you have paid for.",
 "If we offer a free or discounted introductory period, it becomes a paid subscription at the normal price when it ends, unless you cancel at least 24 hours before then. Apple decides who is eligible for an introductory offer.",
 "Refunds are handled by Apple under its policies (reportaproblem.apple.com). This does not affect your legal rights as a consumer.",
 "If a price changes, Apple will tell you in advance and, where its rules require, ask you to agree before you are charged the new price.",
]),
("sub", "When your membership ends"),
("p", "If your subscription ends for any reason, your journal and everything on your device stay exactly as they are, and you keep using Études as your private journal. What you shared on Connected is hidden from everyone straight away. If you rejoin within 60 days, everything comes back as it was. After 60 days it is deleted, and rejoining starts your Connected presence afresh. Your account and profile are kept until you delete your account."),
("h", "5. Your content"),
("ul", [
 "You own what you create and share. You give us permission to store it, process it and show it to the people you choose, only as needed to run Connected. This permission ends when you delete the content or your account, except where the law requires us to keep something (see the Privacy Policy).",
 "Only share what you have the right to share. Recordings of other people’s music, and scores you do not own, may be protected by copyright.",
 "Files you send to a follower can be saved on their device. Once saved there, deleting it from Études cannot reach it.",
 "You are responsible for what you share and for backing up your own device. Deleting your Connected account also erases all Études data on that device, as the button says; it does not delete a copy of your journal in your iCloud account from a time you had iCloud sync turned on, which stays until you remove it.",
]),
("h", "6. Safety on Études Connected"),
("sub", "How Connected keeps you safe"),
("ul", [
 "Only people you approve can follow you and see what you share. Nobody else can see your posts.",
 "Comments on your posts are private between you and the person commenting.",
 "Only people who follow you, and whom you approved, can receive files you send. A stranger cannot send you anything.",
 "You can remove a follower, decline a follow request, delete comments on your posts, and block anyone. A block applies to your Connected account on all your devices. It removes the follow in both directions, hides their posts, comments and requests from you, and stops them asking to follow you or replying to you privately. It doesn’t hide your profile from member search, and it doesn’t take back comments or files they already received.",
 "We use proactive technology to help keep Connected safe and to meet our duties under the Online Safety Act 2023. Before a post or comment is shared, its text is automatically checked against a list of prohibited words, and it is stopped if it matches. The check runs on your device, covers text only (not photos, recordings, videos or files), and is not used for anything else.",
]),
("sub", "What is not allowed"),
("p", "We have no tolerance for objectionable content or abusive users. You must not post, share, send or comment anything that is illegal, or that:"),
("ul", [
 "sexually exploits or endangers children, in any way;",
 "threatens, harasses, bullies, stalks or intimidates anyone;",
 "shares or threatens to share intimate images of someone without their consent, or sends unwanted sexual images;",
 "is pornographic or sexually explicit;",
 "attacks people for their race, religion, sex, sexual orientation, disability, gender identity or other protected characteristic;",
 "promotes or supports terrorism, violence, suicide or self-harm;",
 "is a scam, fraud, spam, or impersonates someone else;",
 "sells or promotes illegal drugs or weapons; or",
 "infringes someone else’s rights, including copyright.",
]),
("p", "You also must not try to get around these rules, the text filter or a block, access anyone else’s account, or interfere with how Études works."),
("sub", "Reporting content"),
("p", "Use Report in the ••• menu on any post or profile, or press and hold a comment. You can also email support@etudes.app. We aim to review reports within 24 hours, and we treat anything involving a risk to a child or to someone’s safety as urgent. If someone is in immediate danger, call 999."),
("sub", "What we do"),
("p", "If content breaks these terms, we remove it. If an account breaks them seriously or repeatedly, we suspend or close it. We report child sexual abuse and exploitation to the National Crime Agency, as the law requires, and report other serious crimes to the police. We will tell you if we remove your content or suspend your account, and why, unless doing so would put someone at risk."),
("sub", "Complaints and appeals"),
("p", "You can complain to us about: (1) illegal content on Études Connected; (2) a decision we made about your content or account, including the text filter blocking something it should not have; and (3) how we meet our duties under the Online Safety Act 2023. This list is not exhaustive."),
("p", "If you think we got a decision wrong, including a removal or suspension, or the text filter blocking something it should not have, email support@etudes.app within 14 days. We will look at it again from scratch and aim to reply within 7 days. If we were wrong, we will restore your content or account. You can also email us with any other complaint about how we keep Études safe; we aim to reply within 7 days."),
("h", "7. Suspending or closing accounts"),
("p", "We may suspend or close a Connected account that seriously or repeatedly breaks these terms, or where the law requires it. If we close your account for a reason other than your breach of these terms, and you have paid for a period you can no longer use, contact us and we will help you request any refund or other remedy you are entitled to, including through Apple where appropriate. You can delete your account yourself at any time in Profile, with or without an active membership."),
("p", "If we remove your content, or suspend or close your account, in breach of these terms, you have the right to bring a claim against us for breach of contract."),
("h", "8. Changes to Études and to these terms"),
("p", "We keep improving Études, so features may change. We will not remove something important you have paid for without good reason, and we will tell you in advance where we can. If we change these terms in a way that matters, we will tell you in the app before the change takes effect. If you do not agree, you can cancel your subscription and delete your account."),
("h", "9. Our responsibility to you"),
("ul", [
 "We make Études with reasonable care and skill, and you have the rights UK consumer law gives you. Nothing in these terms limits those rights.",
 "We do not exclude our liability for death or personal injury caused by our negligence, for fraud, or for anything else the law does not allow us to exclude.",
 "We cannot promise Études will always be available or free of faults, and we are not responsible for losses that were not foreseeable, or for business losses: Études is for personal use.",
 "If Études damages your device or other digital content because we did not use reasonable care and skill, we will repair the damage or compensate you. Please keep your device backed up, as we cannot see or recover what is stored on it or in your iCloud account.",
 "We are not responsible for what other members share. You can report it, and we will act as described in section 6.",
]),
("h", "10. General"),
("p", "These terms are governed by the law of England and Wales, and the courts of England and Wales can hear any dispute. If you live in Scotland or Northern Ireland, you may also bring a case in your local courts, and you keep the protections of your local law. If any part of these terms is found invalid, the rest still applies. If we delay enforcing a term, we can still enforce it later."),
("p", "Questions or complaints: support@etudes.app."),
]

DOCS = {
 "privacy": dict(title="Privacy Policy", page_title="Privacy Policy — Études", path="privacy",
                 desc="How Études handles your data: your private journal stays yours, and Études Connected holds only what you choose to share.",
                 md="privacy-policy.md", blocks=PRIVACY),
 "terms": dict(title="Terms of Use", page_title="Terms — Études", path="terms",
               desc="The terms for using Études and Études Connected: membership, what you share, and safety.",
               md="terms-of-use.md", blocks=TERMS),
}

def all_text(blocks):
    out = []
    for b in blocks:
        if b[0] in ("h", "sub", "p"): out.append(b[1])
        elif b[0] == "ul": out += b[1]
        elif b[0] == "table":
            out += list(b[1]); [out.extend(r) for r in b[2]]
    return out

def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", t)
    t = t.replace("support@etudes.app", '<a href="mailto:support@etudes.app">support@etudes.app</a>')
    t = t.replace("(etudes.app/privacy)", '(<a href="/privacy">etudes.app/privacy</a>)')
    return t

def to_html(d):
    body = []
    for b in d["blocks"]:
        k = b[0]
        if k == "h": body.append(f"      <h2>{inline(b[1])}</h2>")
        elif k == "sub": body.append(f"      <h3>{inline(b[1])}</h3>")
        elif k == "p": body.append(f"      <p>{inline(b[1])}</p>")
        elif k == "ul":
            body.append("      <ul>"); body += [f"        <li>{inline(i)}</li>" for i in b[1]]; body.append("      </ul>")
        elif k == "table":
            body.append("      <table>")
            body.append(f"        <thead><tr><th scope=\"col\">{inline(b[1][0])}</th><th scope=\"col\">{inline(b[1][1])}</th></tr></thead>")
            body.append("        <tbody>")
            body += [f"          <tr><th scope=\"row\">{inline(a)}</th><td>{inline(c)}</td></tr>" for a, c in b[2]]
            body.append("        </tbody>"); body.append("      </table>")
    url = f"https://etudes.app/{d['path']}"
    T, D = html.escape(d["page_title"]), html.escape(d["desc"])
    return f"""<!doctype html>
<html lang="en-GB">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#faf7f5">

  <title>{T}</title>
  <meta name="description" content="{D}">
  <meta name="robots" content="index,follow,max-image-preview:large">
  <link rel="canonical" href="{url}">

  <meta property="og:type" content="website">
  <meta property="og:site_name" content="Études">
  <meta property="og:title" content="{T}">
  <meta property="og:description" content="{D}">
  <meta property="og:url" content="{url}">
  <meta property="og:image" content="https://etudes.app/app-icon-1024x1024.png">
  <meta property="og:image:width" content="1024">
  <meta property="og:image:height" content="1024">
  <meta property="og:image:alt" content="Études app mark">

  <meta name="twitter:card" content="summary">
  <meta name="twitter:title" content="{T}">
  <meta name="twitter:description" content="{D}">
  <meta name="twitter:image" content="https://etudes.app/app-icon-1024x1024.png">

  <link rel="icon" type="image/png" href="/app-icon-1024x1024.png">
  <link rel="apple-touch-icon" href="/app-icon-1024x1024.png">
  <link rel="stylesheet" href="/styles.css">
  <link rel="stylesheet" href="/legal.css">

  <script type="application/ld+json">
{{
  "@context": "https://schema.org",
  "@type": "WebPage",
  "name": "{d['page_title']}",
  "url": "{url}",
  "description": "{d['desc']}",
  "isPartOf": {{
    "@type": "WebSite",
    "name": "Études",
    "url": "https://etudes.app/"
  }}
}}
  </script>
</head>
<body>
  <main class="page legal">
    <article class="legal-text" aria-labelledby="doc-title">
      <a class="back" href="/">Back to Études</a>
      <h1 id="doc-title">Études — {html.escape(d['title'])}</h1>
      <p class="updated">Last updated: {DATE}</p>
{chr(10).join(body)}
    </article>

    <footer class="footer">
      <a class="support" href="mailto:support@etudes.app">support@etudes.app</a>
      <p class="copyright">© 2026 SD Songs Limited</p>
      <nav class="legal-links" aria-label="Legal">
        <a href="/privacy">Privacy</a>
        <a href="/terms">Terms</a>
      </nav>
    </footer>
  </main>
</body>
</html>
"""

def to_md(d):
    out = [f"# Études — {d['title']}", "",
           f"Published at https://etudes.app/{d['path']}. Last updated: {DATE}.", ""]
    for b in d["blocks"]:
        k = b[0]
        if k == "h": out += [f"## {b[1]}", ""]
        elif k == "sub": out += [f"### {b[1]}", ""]
        elif k == "p": out += [b[1], ""]
        elif k == "ul": out += [f"- {i}" for i in b[1]] + [""]
        elif k == "table":
            out += [f"| {b[1][0]} | {b[1][1]} |", "|---|---|"] + [f"| {a} | {c} |" for a, c in b[2]] + [""]
    return "\n".join(out)

if __name__ == "__main__":
    repo, site = sys.argv[1], sys.argv[2]
    os.makedirs(repo, exist_ok=True)
    for d in DOCS.values():
        for t in all_text(d["blocks"]):
            assert "Solo" not in t, t[:60]
            assert "iPhone" not in t.replace("iPhone and iPad app", ""), t[:60]
            assert "[" not in t, t[:60]
        open(os.path.join(repo, d["md"]), "w").write(to_md(d))
        open(os.path.join(site, d["path"] + ".html"), "w").write(to_html(d))
    print("built")
