# Katha Quest setup

The app runs without Firebase: it keeps everything on the device and shows
"Saving on this device" on the quest map in debug builds. These steps connect it.

## 1. Firebase project (`kathaquest-7a252`)

Done:
- Android and iOS apps registered (`flutterfire configure`), config files committed.
- Firestore `(default)` database in `asia-south1` (Mumbai), rules deployed
  (`firebase deploy --only firestore:rules`).
- Seed content uploaded (`tool/seed`: `GOOGLE_CLOUD_QUOTA_PROJECT=kathaquest-7a252 node seed_firestore.mjs`).

Still to do in the console (cannot be done from the CLI without upgrading to Identity Platform):
- Build › Authentication › **Get started**, then Sign-in method › **Anonymous** › Enable.
  Until then the app keeps working on device storage and says so on the quest map (debug builds).

App Check, Crashlytics, Remote Config and Analytics are added in later build steps.

## Story review

Release builds only show chapters whose `reviewedBy` and `reviewedOn` are set.
After a subject expert checks a chapter, fill in both fields in
`assets/content/chapters.json` and run the seed script again. Debug builds show
every chapter, so stories can be tried before review.

## 2. Later steps

- RevenueCat (step 7): products `epic_ramayana`, `epic_mahabharata`, `epic_sakhis`,
  `lifetime_all`; entitlements `ramayana`, `mahabharata`, `sakhis`, `all_access`.
- Release signing (step 10): a new upload keystore for Katha Quest. Never reuse Akhar's.
