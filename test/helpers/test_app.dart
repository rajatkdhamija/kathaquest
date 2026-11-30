import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/app/katha_app.dart';
import 'package:kathaquest/app/providers.dart';
import 'package:kathaquest/app/router.dart';
import 'package:kathaquest/core/services/audio_service.dart';
import 'package:kathaquest/core/storage/key_value_store.dart';
import 'package:kathaquest/core/theme/app_text.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/parent_gate/parent_gate.dart';
import 'package:kathaquest/features/paywall/data/purchases_service.dart';
import 'package:kathaquest/features/profile/data/child_repository.dart';
import 'package:kathaquest/features/profile/domain/child_profile.dart';
import 'package:material_ui/material_ui.dart';

/// A child saved before the app starts.
const ChildProfile testChild = ChildProfile(
  id: 'c1',
  name: 'Aarav',
  ageMode: AgeMode.gentle,
  language: StoryLanguage.en,
);

/// The whole app on device storage, bundled content (including unreviewed
/// chapters), silent audio and the pretend store.
final class TestApp {
  TestApp({List<ChildProfile> children = const [testChild], this.overrides = const []}) {
    if (children.isNotEmpty) {
      store.setJson(LocalChildRepository.childrenKey, {
        'children': [
          for (final child in children) {'id': child.id, ...child.toJson()},
        ],
      });
    }
  }

  final MemoryStore store = MemoryStore();
  final SilentAudioService audio = SilentAudioService();
  late final FakePurchasesService purchases = FakePurchasesService(store, delay: Duration.zero);
  final List<Override> overrides;

  /// A fresh bundle per app: rootBundle caches futures, and a future cached in
  /// an earlier test's fake-async zone never completes in the next test.
  final AssetBundle bundle = PlatformAssetBundle();

  /// The parent gate always asks 3 × 4 (Random(0) gives 0 and 0).
  static const String gateAnswer = '12';

  Widget build() => ProviderScope(
    overrides: [
      environmentProvider.overrideWithValue(const AppEnvironment(firebaseReady: false, usesFakeStore: true)),
      keyValueStoreProvider.overrideWithValue(store),
      accountProvider.overrideWith((ref) async => const Account(uid: 'local-test', isCloud: false)),
      contentRepositoryProvider.overrideWithValue(BundledContentRepository(bundle: bundle, includeUnreviewed: true)),
      audioServiceProvider.overrideWithValue(audio),
      childRepositoryProvider.overrideWithValue(LocalChildRepository(store)),
      purchasesServiceProvider.overrideWithValue(purchases),
      gateRandomProvider.overrideWith((ref) => _ZeroRandom()),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 1, 9)),
      ...overrides,
    ],
    child: const KathaApp(),
  );

  Future<void> start(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }

  Future<void> go(WidgetTester tester, String location) async {
    container(tester).read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(KathaApp)));
}

final class _ZeroRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;
}

/// A phone-sized screen (360 × 800), reset after the test.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Scrolls [finder] into view in the page's main scroll view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 150, scrollable: find.byType(Scrollable).hitTestable().last);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Answers the parent gate.
Future<void> passGate(WidgetTester tester) async {
  expect(find.text('Grown-ups only'), findsOneWidget);
  await tester.enterText(find.byKey(const Key('parentGateAnswer')), TestApp.gateAnswer);
  await tester.tap(find.text('Continue').last);
  await tester.pumpAndSettle();
}
