import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/app/routes.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/paywall/domain/access.dart';
import 'package:kathaquest/features/progress/domain/progress.dart';
import 'package:kathaquest/features/quest_map/domain/chapter_slots.dart';

import '../../helpers/test_app.dart';

void main() {
  late ContentLibrary library;

  setUpAll(() async => library = await BundledContentRepository(includeUnreviewed: true).load());

  List<SlotState> states(
    String realmId, {
    ChildProgress progress = const ChildProgress(),
    Access access = const Access(),
  }) => ChapterSlots.of(
    realm: library.realm(realmId)!,
    chapters: library.chaptersOf(realmId),
    progress: progress,
    access: access,
  ).map((slot) => slot.state).toList();

  test('unpublished chapters are coming soon; a paid chapter is locked without its pack', () {
    expect(states('ramayana'), [
      SlotState.comingSoon,
      SlotState.comingSoon,
      SlotState.comingSoon,
      SlotState.locked,
      SlotState.comingSoon,
      SlotState.comingSoon,
    ]);
    expect(states('ramayana', access: const Access({'ramayana'}))[3], SlotState.upNext);
    expect(states('ramayana', access: const Access({Entitlements.allAccess}))[3], SlotState.upNext);
    expect(states('ramayana', access: const Access({'sakhis'}))[3], SlotState.locked);
  });

  test('the free first sakhi is up next, then done', () {
    expect(states('sakhis').first, SlotState.upNext);
    final done = ChildProgress(
      chapters: {
        'sakhis-01-bhai-lalo': ChapterProgress(
          chapterId: 'sakhis-01-bhai-lalo',
          status: ChapterStatus.completed,
          scenesDone: 5,
          completedAt: DateTime(2026),
        ),
      },
    );
    expect(states('sakhis', progress: done).first, SlotState.done);
    expect(ChapterSlots.count(library.realm('sakhis')!, library.chaptersOf('sakhis'), done), (done: 1, total: 7));
  });

  testWidgets('a locked chapter leads to the paywall; buying the pack opens it', (tester) async {
    final app = TestApp();
    await app.start(tester);
    await tapVisible(tester, find.text('Ramayana'));
    expect(find.text('The journey to Lanka'), findsOneWidget);
    expect(find.text('Building the bridge'), findsOneWidget);

    await tapVisible(tester, find.text('Unlock'));
    expect(find.text('Unlock quests'), findsOneWidget);
    expect(find.text('Best value'), findsOneWidget);
    expect(find.text(r'$12.99'), findsOneWidget);
    expect(find.text('Ramayana pack'), findsOneWidget);

    await tapVisible(tester, find.text('Ramayana pack'));
    await tapVisible(tester, find.text('Continue'));
    await passGate(tester);
    expect(app.purchases.active, {'ramayana'});
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('the paywall preselects lifetime all access', (tester) async {
    final app = TestApp();
    await app.start(tester);
    await app.go(tester, Routes.quests);
    await tester.scrollUntilVisible(find.text('Panchatantra'), 150);
    await tester.tap(find.text('Panchatantra'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Continue'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(app.purchases.active, isEmpty, reason: 'no purchase without the parent gate');
    await tapVisible(tester, find.text('Continue'));
    await passGate(tester);
    expect(app.purchases.active, {Entitlements.allAccess});
  });
}
