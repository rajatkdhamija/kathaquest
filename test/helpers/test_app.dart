import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/app/katha_app.dart';
import 'package:kathaquest/app/providers.dart';
import 'package:kathaquest/core/services/audio_service.dart';
import 'package:kathaquest/core/storage/key_value_store.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:material_ui/material_ui.dart';

/// The whole app on device storage, bundled content (including unreviewed
/// chapters) and silent audio.
Widget testApp({KeyValueStore? store, SilentAudioService? audio, List<Override> overrides = const []}) => ProviderScope(
  overrides: [
    environmentProvider.overrideWithValue(const AppEnvironment(firebaseReady: false)),
    keyValueStoreProvider.overrideWithValue(store ?? MemoryStore()),
    accountProvider.overrideWith((ref) async => const Account(uid: 'local-test', isCloud: false)),
    contentRepositoryProvider.overrideWithValue(
      BundledContentRepository(bundle: PlatformAssetBundle(), includeUnreviewed: true),
    ),
    audioServiceProvider.overrideWithValue(audio ?? SilentAudioService()),
    ...overrides,
  ],
  child: const KathaApp(),
);

/// A phone-sized screen (360 × 800), reset after the test.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
