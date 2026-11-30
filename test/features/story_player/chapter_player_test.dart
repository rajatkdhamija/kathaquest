import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/app/app_state.dart';
import 'package:kathaquest/app/routes.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/profile/data/child_repository.dart';
import 'package:kathaquest/features/story_player/domain/chapter_run.dart';
import 'package:kathaquest/features/story_player/presentation/chapter_player_screen.dart';

import '../../helpers/test_app.dart';

const String lalo = 'sakhis-01-bhai-lalo';

Future<void> tapText(WidgetTester tester, String text) => tapVisible(tester, find.text(text));

/// Plays Bhai Lalo's roti with the right answers up to the last scene.
Future<void> playLaloToEnd(WidgetTester tester) async {
  await tapText(tester, 'Next');
  await tapText(tester, 'Next');
  await tapText(tester, "Bhai Lalo's simple roti");
  await tapText(tester, 'Next');
  await tapText(tester, 'That the roti was earned honestly');
  await tapText(tester, 'Next');
  expect(find.text('5/5'), findsOneWidget);
}

void main() {
  testWidgets('a wrong pick explains and lets the child try again; the right one moves the story on', (tester) async {
    final app = TestApp();
    await app.start(tester);
    await app.go(tester, Routes.chapter(lalo));
    expect(find.text('1/5'), findsOneWidget);
    expect(find.textContaining('Bhai Mardana'), findsOneWidget);

    await tapText(tester, 'Listen');
    expect(app.audio.played, ['audio/en/$lalo-s1.mp3']);
    expect(find.text('Narration is coming soon.'), findsOneWidget);

    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    expect(find.text('3/5'), findsOneWidget);

    await tapText(tester, "Malik Bhago's grand feast");
    expect(find.textContaining('Think about how each meal was earned'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(find.text('3/5'), findsOneWidget, reason: 'cannot skip a question');

    await tapText(tester, "Bhai Lalo's simple roti");
    expect(find.textContaining('earned by honest work.'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(find.text('4/5'), findsOneWidget);

    // Leaving part-way keeps the place reached.
    final progress = await LocalChildRepository(app.store).loadProgress(testChild.id);
    expect(progress.chapters[lalo]?.scenesDone, 3);
    expect(progress.isCompleted(lalo), isFalse);
  });

  testWidgets('finishing saves progress, earns stars and the card, then shows the reward', (tester) async {
    final app = TestApp();
    await app.start(tester);
    await app.go(tester, Routes.chapter(lalo));
    await playLaloToEnd(tester);
    await tapText(tester, 'Finish');

    expect(find.text('New card found!'), findsOneWidget);
    expect(find.text('+40 stars · 1 of 2 cards'), findsOneWidget);
    expect(find.text('Value badge: Honest work'), findsOneWidget);
    expect(find.text('What is something you earned by working hard?'), findsOneWidget);

    final repository = LocalChildRepository(app.store);
    expect((await repository.loadChildren()).single.stars, 40);
    final progress = await repository.loadProgress(testChild.id);
    expect(progress.isCompleted(lalo), isTrue);
    expect(progress.hasCard('lalo-roti'), isTrue);

    await tapText(tester, 'See my cards');
    expect(find.text('1 of 2 found'), findsOneWidget);
    expect(find.text("Bhai Lalo's roti"), findsOneWidget);
  });

  testWidgets('playing a finished chapter again earns no more stars', (tester) async {
    final app = TestApp();
    await app.start(tester);
    for (var round = 0; round < 2; round++) {
      await app.go(tester, Routes.chapter(lalo));
      await playLaloToEnd(tester);
      await tapText(tester, 'Finish');
    }
    expect(find.text('You finished it again!'), findsOneWidget);
    expect(find.text('1 of 2 cards'), findsOneWidget);
    expect((await LocalChildRepository(app.store).loadChildren()).single.stars, 40);
  });

  testWidgets('a custom finish handler gets the completed run', (tester) async {
    final finished = <ChapterRun>[];
    final app = TestApp(
      overrides: [
        chapterFinishedProvider.overrideWithValue((context, ref, run) async {
          finished.add(run);
        }),
      ],
    );
    await app.start(tester);
    await app.go(tester, Routes.chapter(lalo));
    await playLaloToEnd(tester);
    await tapText(tester, 'Finish');
    expect(finished.single.isComplete, isTrue);
    expect(finished.single.mistakes, 0);
  });

  for (final mode in AgeMode.values) {
    testWidgets('${mode.name} mode tells the sakhi ${mode == AgeMode.full ? 'in full' : 'gently'}', (tester) async {
      final app = TestApp(children: [testChild.copyWith(ageMode: mode)]);
      await app.start(tester);
      await app.go(tester, Routes.chapter(lalo));
      await tapText(tester, 'Next');
      await tapText(tester, 'Next');
      await tapText(tester, "Bhai Lalo's simple roti");
      await tapText(tester, 'Next');
      expect(find.textContaining('Blood drips'), mode == AgeMode.full ? findsOneWidget : findsNothing);
      expect(find.textContaining('Milk drips'), findsOneWidget);
      expect(app.container(tester).read(storyPrefsProvider).ageMode, mode);
    });
  }

  testWidgets('a chapter that does not exist says so', (tester) async {
    final app = TestApp();
    await app.start(tester);
    await app.go(tester, Routes.chapter('nope'));
    expect(find.text('This story is not here yet.'), findsOneWidget);
  });
}
