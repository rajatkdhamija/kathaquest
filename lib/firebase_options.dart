// Placeholder until the Firebase project exists. Replace this file by running
// `flutterfire configure --project=moonpip-kathaquest --platforms=android,ios`
// (see docs/setup.md). Until then the app runs on device storage only.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase is not configured yet: run flutterfire configure.');
}
