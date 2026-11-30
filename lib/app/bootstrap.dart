import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/audio_service.dart';
import '../core/services/auth_service.dart';
import '../core/services/media_resolver.dart';
import '../core/storage/key_value_store.dart';
import '../features/content/data/content_repository.dart';
import '../firebase_options.dart';
import 'katha_app.dart';
import 'providers.dart';

/// Builds every service once and starts the app. This is the only place that
/// decides between Firebase and on-device implementations.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/google_fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['google_fonts'], license);
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final store = await SharedPreferencesStore.open();
  final firebaseReady = await _initFirebase();
  // Debug builds also show chapters still waiting for an expert review.
  final bundledContent = BundledContentRepository(includeUnreviewed: kDebugMode);

  runApp(
    ProviderScope(
      overrides: [
        environmentProvider.overrideWithValue(AppEnvironment(firebaseReady: firebaseReady)),
        keyValueStoreProvider.overrideWithValue(store),
        audioServiceProvider.overrideWithValue(JustAudioService(BundledMediaResolver())),
        accountProvider.overrideWith((ref) => _signIn(store, firebaseReady: firebaseReady)),
        contentRepositoryProvider.overrideWithValue(
          firebaseReady
              ? FirestoreContentRepository(FirebaseFirestore.instance, bundledContent, includeUnreviewed: kDebugMode)
              : bundledContent,
        ),
      ],
      child: const KathaApp(),
    ),
  );
}

Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } on Object catch (error) {
    debugPrint('Firebase not connected, running on device storage: $error');
    return false;
  }
  // Stories must work offline once downloaded.
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  return true;
}

/// Anonymous sign-in, falling back to a device-only id when Firebase is not
/// connected or sign-in fails (for example on first launch with no network).
Future<Account> _signIn(KeyValueStore store, {required bool firebaseReady}) async {
  if (firebaseReady) {
    try {
      final isNewAccount = FirebaseAuth.instance.currentUser == null;
      final uid = await FirebaseAuthService(FirebaseAuth.instance).ensureSignedIn();
      if (isNewAccount) {
        // Not awaited: offline, a Firestore write only completes once the
        // server confirms it, and nothing should wait for that.
        unawaited(
          FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .set({'createdAt': FieldValue.serverTimestamp()}, SetOptions(merge: true))
              .catchError((Object _) {}),
        );
      }
      return Account(uid: uid, isCloud: true);
    } on Object catch (error) {
      debugPrint('Anonymous sign-in failed, staying on device storage for now: $error');
    }
  }
  return Account(uid: await LocalAuthService(store).ensureSignedIn(), isCloud: false);
}
