# Katha Quest — interactive mythology and history quests for kids

Kids app (ages 5–11) with interactive story quests from the Ramayana, the Mahabharata and the Sakhis of Guru Nanak Dev Ji. The child listens to narrated scenes and makes choices; the story always stays true to the original tradition. Parents pay. Market: India and Indian diaspora families.

Visual and UX reference: `prototype/index.html` (open in a browser, "Katha Quest" tab). Match its screens, colours and tone.

## Identity

- Publisher / developer name: Moonpip Studio
- Domain: moonpipstudio.com
- Android applicationId: `com.moonpipstudio.kathaquest`
- iOS bundle identifier: `com.moonpipstudio.kathaquest`
- Flutter create command: `flutter create --org com.moonpipstudio --project-name kathaquest .`
- Firebase project id: `kathaquest-7a252` (created in the console as "kathaquest"; project ids cannot be changed)
- Support email: support@moonpipstudio.com
- Privacy policy URL: https://moonpipstudio.com/kathaquest/privacy
- The package name cannot be changed after the first Play Store upload. Never change it.

## Stack

- Flutter (latest stable), single codebase for Android + iOS
- State: Riverpod. Routing: go_router
- Backend: Firebase (Auth, Firestore, Storage, Remote Config, Analytics, Crashlytics)
- Purchases: RevenueCat (`purchases_flutter`)
- Animation: Rive for scenes and characters; Lottie only for small UI effects
- Audio: `just_audio`; pre-recorded narration per language (English, Hindi, Punjabi), stored in Firebase Storage and cached for offline play
- Fonts: Baloo 2 (UI), Nunito (body), Baloo Paaji 2 (Gurmukhi), Noto Sans Devanagari (Hindi), via `google_fonts`, bundled for offline use

## Design tokens (from prototype)

- Background #FFFFFF, card #F1F6F5, primary vermilion #E2442F, secondary teal #0F6B6B, accent gold #F2B134, text #1C1A17, muted #5D6461, border #DFE8E6
- Big rounded buttons (radius 18, height 54) with a darker bottom "press" shadow
- Collectible cards use a gold-to-vermilion gradient frame
- Minimum tap target 44px

## Content rules (must follow)

- Every story is faithful to its source tradition. A choice never changes the canonical outcome: a wrong pick shows a short, kind explanation and lets the child try again.
- Sikh sakhis: never show any image, face, silhouette or voice acting of the Sikh Gurus. Show places, objects, nature and other people only. Narration refers to Guru Ji respectfully ("Guru Nanak Dev Ji").
- Gentle mode (ages 5–7): battles and deaths are told, not shown; no blood or weapons striking anyone.
- Every story is reviewed by a subject expert before release. Store reviewer name and date in the story document.
- No content that mocks or ranks one tradition against another.
- Parents choose which traditions their child sees.

## Content structure

Realms (each is one epic or collection):
1. Ramayana: The journey to Lanka (6 chapters: Leaving Ayodhya, The golden deer, Jatayu the brave, Building the bridge, The great battle, Coming home: Diwali)
2. Mahabharata (8 chapters, starting with Arjuna's aim)
3. Sakhis of Guru Nanak Dev Ji (7 sakhis, starting with Bhai Lalo's roti)
4. Later: Panchatantra, Jataka tales

Each chapter = 3–5 scenes. Each scene: illustration/Rive animation, narration audio, text, optional choice. Chapter end = reward (collectible card, value badge, "talk about it tonight" family question).

Stories are data, not code. New chapters ship through Firestore without an app update.

## Story JSON schema (Firestore + local cache)

```json
{
  "id": "ramayana-04-setu",
  "realmId": "ramayana",
  "order": 4,
  "title": { "en": "Building the bridge", "hi": "...", "pa": "..." },
  "isFree": false,
  "ageModes": ["gentle", "full"],
  "reviewedBy": "Name", "reviewedOn": "2026-12-01",
  "scenes": [
    {
      "id": "s3",
      "art": "rive/ramayana/setu.riv", "artState": "squirrel_idle",
      "audio": { "en": "audio/en/ramayana-04-s3.mp3" },
      "text": { "en": "The vanaras are carrying huge rocks..." },
      "choice": {
        "question": { "en": "How can she help?" },
        "options": [
          { "text": { "en": "Carry a big rock" }, "correct": false, "feedback": { "en": "Too heavy for a squirrel! Think smaller." } },
          { "text": { "en": "Roll in the sand and shake it between the stones" }, "correct": true, "feedback": { "en": "That is exactly what she did!" } }
        ]
      }
    }
  ],
  "reward": {
    "cardId": "gilhari",
    "value": { "name": { "en": "Seva" }, "meaning": { "en": "Helping, even when your help is small" } },
    "talkPrompt": { "en": "When did you help someone, even in a small way?" },
    "stars": 40
  }
}
```

## Screens (MVP)

- Onboarding: child name, age band (5–7 gentle, 8–11 full), narration language
- Quest map (home): level + XP bar, stars, realm cards with progress, locked realms
- Quest chapters: chapter list with done / up next / locked states
- Story scene: animation, Listen button, narration text, choice buttons, feedback panel
- Chapter reward: collectible card reveal, value badge, family talk question
- Card collection: grid with found cards and locked silhouettes, filter by realm
- Parent settings (behind parent gate): traditions on/off, age mode, narration language, progress per child
- Paywall (behind parent gate before purchase)

Bottom tabs: Quests, Cards, Parent.

## Monetization (one-time purchases, no subscription)

- Free: first chapter of every realm
- Epic pack: ₹249 / $3.99 each, non-consumable, unlocks one realm forever (product ids: `epic_ramayana`, `epic_mahabharata`, `epic_sakhis`)
- Lifetime all-access: ₹799 / $12.99, non-consumable, unlocks every realm now and in future (product id: `lifetime_all`, RevenueCat entitlement `all_access`)
- Each epic pack grants its own RevenueCat entitlement (`ramayana`, `mahabharata`, `sakhis`); `all_access` unlocks everything
- Restore purchases button on paywall and in parent settings
- Paywall preselects Lifetime and shows it as the best value

## Data model (Firestore)

- `users/{uid}`: parent account (anonymous auth, upgradeable to Google/Apple sign-in)
- `users/{uid}/children/{childId}`: name, ageMode, language, stars, level, hiddenRealms[] (traditions a parent turned off)
- `users/{uid}/children/{childId}/progress/{chapterId}`: status, scenesDone, completedAt
- `users/{uid}/children/{childId}/cards/{cardId}`: foundAt
- Profiles and progress are saved on the device first and mirrored to Firestore (`SyncedChildRepository`); a new install restores from Firestore
- `content/realms/items/{realmId}`: title, subtitle, icon, color, order, plannedChapters, isComingSoon
- `content/chapters/items/{chapterId}`: story JSON above
- `content/cards/items/{cardId}`: name, art, realmId, order
- Bundled copies live in `assets/content/{realms,chapters,cards}.json` (first launch works offline); `tool/seed/seed_firestore.mjs` uploads them
- A scene may add `textGentle` (a softer telling for gentle mode). Chapters with no `reviewedBy`/`reviewedOn` are hidden in release builds

## Kids and store compliance (must follow)

- Google Play Families policy and Apple Kids category
- Parent gate (random multiplication question) before: any purchase, parent settings, external links
- No third-party ads, no behavioural analytics on children; Firebase Analytics with ad ID collection disabled
- COPPA/GDPR-K: collect only the child's first name and age band; no photos, no contact info, no chat
- All content must work offline once downloaded

## Build order

1. Project setup, theme, fonts, routing, Firebase init, anonymous auth
2. Story JSON model, Firestore loading with local cache, seed script for Ramayana chapter 4 and Bhai Lalo sakhi
3. Story scene player: art, narration audio, text, choice + feedback flow
4. Quest map + chapter list + chapter reward + card collection
5. Progress, stars, levels, cards saved per child
6. Parent gate + parent settings (traditions filter, age mode, language)
7. RevenueCat: epic packs, lifetime, restore, entitlement gating
8. Rive scenes for the first 3 chapters of each realm
9. Hindi and Punjabi narration and text
10. Store listings, privacy policy, Families/Kids review checklist

## Working rules

- Work one step at a time from the build order; stop after each step and summarise what changed
- Keep widgets small, one feature per folder under `lib/features/`
- Never hard-code story text in widgets; everything comes from story JSON
- Write tests for choice logic, entitlement gating, parent gate and progress saving
