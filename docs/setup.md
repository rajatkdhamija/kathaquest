# Katha Quest setup

The app runs without Firebase: it keeps everything on the device and shows
"Saving on this device" on the quest map in debug builds. These steps connect it.

## 1. Firebase project

1. In the Firebase console (signed in as the studio account), create the project
   `moonpip-kathaquest`. Turn Google Analytics on, then in its settings turn off
   ad ID collection and Google signals (kids app).
2. Build › Authentication › Sign-in method: enable **Anonymous**.
3. Build › Firestore Database: create it in production mode, region `asia-south1`
   (India is the main market) or `nam5` if most families are abroad.
4. Build › Storage: enable it in the same region.
5. Connect the app (from this folder):

   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure --project=moonpip-kathaquest --platforms=android,ios \
     --android-package-name=com.moonpipstudio.kathaquest --ios-bundle-id=com.moonpipstudio.kathaquest
   ```

   This replaces `lib/firebase_options.dart` and adds `google-services.json` and
   `GoogleService-Info.plist`.
6. Run the app. In a debug build the quest map should now say "Signed in to Firebase",
   and Authentication › Users shows one anonymous user.

7. Publish the Firestore rules and upload the seed stories:

   ```sh
   firebase deploy --only firestore:rules
   cd tool/seed && npm install
   gcloud auth application-default login        # as the studio account
   GOOGLE_CLOUD_QUOTA_PROJECT=moonpip-kathaquest node seed_firestore.mjs
   ```

   The quest map (debug builds) shows "Content: 5 realms, 2 chapters, 2 cards".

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
