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

## 2. RevenueCat (one-time purchases)

The app works without RevenueCat in debug builds (a pretend store with the launch
prices). To sell for real:

1. RevenueCat › new project "Katha Quest" (or a new app in the studio project).
2. Entitlements: `ramayana`, `mahabharata`, `sakhis`, `all_access`.
3. Products (non-consumable, one-time):
   - `epic_ramayana`, `epic_mahabharata`, `epic_sakhis` at $3.99 / ₹249, each attached to its realm entitlement
   - `lifetime_all` at $12.99 / ₹799, attached to `all_access`
4. Offering `default` (Current) with one package per product.
5. Keys go in `config/release.json` (git-ignored) as `RC_GOOGLE_KEY` / `RC_APPLE_KEY`;
   a Test Store key for debug builds goes in `config/debug.json` as `RC_TEST_KEY`.
   Run with `--dart-define-from-file=config/debug.json`.

## 3. Release signing (step 10)

A new upload keystore for Katha Quest. Never reuse Akhar's.

## Story review

Release builds only show chapters whose `reviewedBy` and `reviewedOn` are set.
After a subject expert checks a chapter, fill in both fields in
`assets/content/chapters.json` and run the seed script again. Debug builds show
every chapter, so stories can be tried before review.

## 2. Later steps

- RevenueCat (step 7): products `epic_ramayana`, `epic_mahabharata`, `epic_sakhis`,
  `lifetime_all`; entitlements `ramayana`, `mahabharata`, `sakhis`, `all_access`.
- Release signing (step 10): a new upload keystore for Katha Quest. Never reuse Akhar's.
