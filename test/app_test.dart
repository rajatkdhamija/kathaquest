import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/app/katha_app.dart';
import 'package:kathaquest/app/providers.dart';
import 'package:kathaquest/core/storage/key_value_store.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app() => ProviderScope(
    overrides: [
      environmentProvider.overrideWithValue(const AppEnvironment(firebaseReady: false)),
      keyValueStoreProvider.overrideWithValue(MemoryStore()),
      accountProvider.overrideWith((ref) async => const Account(uid: 'local-test', isCloud: false)),
      contentRepositoryProvider.overrideWithValue(BundledContentRepository(includeUnreviewed: true)),
    ],
    child: const KathaApp(),
  );

  testWidgets('opens on the quest map and switches between the three tabs', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Choose your quest'), findsOneWidget);
    expect(find.text('Saving on this device (Firebase not connected)'), findsOneWidget);
    expect(find.text('Content: 5 realms, 2 chapters, 2 cards'), findsOneWidget);

    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(find.text('My cards'), findsOneWidget);

    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    expect(find.text('Parent settings'), findsOneWidget);

    await tester.tap(find.text('Quests'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your quest'), findsOneWidget);
  });
}
