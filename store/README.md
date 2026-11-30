# Katha Quest store listing

## Graphics (ready to upload)

| File | Where it goes |
| --- | --- |
| `play-icon-512.png` | Play Console › Store listing › App icon (512×512, no transparency) |
| `feature-graphic-1024x500.png` | Play Console › Store listing › Feature graphic |
| `screenshots/phone_1.png` … `phone_6.png` | Play Console › Store listing › Phone screenshots (1080×1920), in this order |

Sources in `src/`, rendered with headless Chrome at exact sizes:

- `icon.svg` / `icon.html` → `icon-1024.png` (full icon, also iOS) and `icon-fg.html` → `icon-fg-1024.png`
  (adaptive foreground). After changing the icon run `dart run flutter_launcher_icons`, then
  `git checkout ios/Runner.xcodeproj/project.pbxproj` (the tool edits an unrelated Xcode setting).
- `feature.html` → the feature graphic.
- `shot_N.html` + `raw/*.png` → framed screenshots. `raw/` holds Pixel 4 captures (1080×2280)
  cropped to 1080×2067 to remove the status and navigation bars.

## Listing text

**App name** (30): Katha Quest: Story Adventures

**Short description** (80): Interactive Ramayana, Mahabharata and Sikh sakhi stories for kids 5 to 11.

**Full description**:

> Katha Quest brings the great stories of India to life for children aged 5 to 11. Listen to narrated scenes from the Ramayana, the Mahabharata and the Sakhis of Guru Nanak Dev Ji, and make choices along the way.
>
> TRUE TO THE TRADITION
> Every choice keeps the original story. If your child picks something that didn't happen, a short, kind explanation helps them think again, and the story carries on as it was told. Every story is reviewed by a subject expert before release.
>
> CARDS, VALUES AND FAMILY TALK
> Each chapter ends with a collectible card, a value badge such as Seva (helping, even when your help is small) or Kirat karni (honest work), and a question to talk about together at bedtime.
>
> ENGLISH, HINDI AND PUNJABI
> Stories and narration in English, हिन्दी and ਪੰਜਾਬੀ. Works offline once installed.
>
> MADE FOR FAMILIES
> • Gentle mode for ages 5 to 7: battles are told, not shown
> • Parents choose which traditions their child sees
> • Sakhis never show an image of the Gurus: only places, objects and nature
> • No ads, no chat, no microphone or camera
> • We only ask for a child's first name and age
> • Purchases, settings and links sit behind a parent gate
>
> PRICING
> The first chapter of every quest is free. Unlock one epic forever with an epic pack, or every quest now and in the future with All access. One-time purchases: no subscription, nothing to cancel.
>
> Questions? support@moonpipstudio.com

**Category**: Education (tags: Kids, Storytelling)
**Contact email**: support@moonpipstudio.com
**Website**: https://moonpipstudio.com/kathaquest
**Privacy policy**: https://moonpipstudio.com/kathaquest/privacy

## Play Console forms (drafts: check each answer against the build you upload)

**Target audience and content**
- Target age groups: 5 and under, 6–8, 9–12 (ages 5 to 11). The app is designed for children, so it joins the Families programme.
- Appeals to children: yes. Ads: no ads.

**Content rating (IARC questionnaire)**
- Category: Reference, News or Educational.
- Violence: references to battles in traditional stories, told in words only; no depicted violence. Gentle mode leaves battles out.
- Blood: the full (8–11) telling of Bhai Lalo's sakhi says blood drips from food, as in the traditional sakhi; text only, no image.
- Fear, sexuality, language, drugs, gambling: none.
- User interaction / sharing: none. Location: no. Digital purchases: yes.

**Data safety**
- Data collected: Personal info › Name (child's first name; app functionality; not shared; optional to provide? required for a profile).
  App activity › Other actions (story progress, cards; app functionality). App info and performance: none yet.
- Purchase history: handled by Google Play; RevenueCat processes entitlement status (app functionality).
- Data shared with third parties: none (Firebase and RevenueCat act as service providers).
- Encrypted in transit: yes. Users can request deletion: yes, by email to support@moonpipstudio.com.
- Account creation: none for users (anonymous id only).

**App access**: all features available without login; purchases can be tested with Play's licence testers.

**Ads**: no. **Government app**: no. **Financial features**: none. **Health**: none.

## Before the first upload

- [ ] Expert review of both seed chapters, then set `reviewedBy` / `reviewedOn` in `assets/content/chapters.json`
      (release builds show only reviewed chapters) and re-run `tool/seed/seed_firestore.mjs`
- [ ] RevenueCat products and keys (docs/setup.md §2), then `flutter build appbundle --release --dart-define-from-file=config/release.json`
- [ ] Enable Anonymous sign-in in Firebase Authentication
- [ ] Play App Signing: the upload key is `~/keys/kathaquest/kathaquest-upload.jks`
      (SHA-256 EA:D4:71:9A:D0:CE:17:2B:5E:15:94:29:AD:DF:22:08:FD:F1:4A:A1:3E:3A:7B:D4:87:73:A4:DD:B8:3A:3F:C4). Back up `~/keys/kathaquest/`.
- [ ] Personal Play account: closed test with 12+ testers for 14 days before production
