import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kathaquest/app/app_state.dart';
import 'package:kathaquest/app/router.dart';
import 'package:kathaquest/core/services/audio_service.dart';
import 'package:kathaquest/core/theme/app_text.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/story_player/domain/chapter_run.dart';
import 'package:kathaquest/features/story_player/presentation/chapter_player_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

final Finder _scrollable = find.descendant(
  of: find.byKey(const Key('chapterScroll')),
  matching: find.byType(Scrollable),
);

void main() {
  Future<GoRouter> open(
    WidgetTester tester,
    String chapterId, {
    List<ChapterRun>? finished,
    SilentAudioService? audio,
  }) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      testApp(
        audio: audio,
        overrides: [
          if (finished != null)
            chapterFinishedProvider.overrideWithValue((context, ref, run) async {
              finished.add(run);
            }),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final router = ProviderScope.containerOf(tester.element(find.text('Choose your quest'))).read(routerProvider);
    unawaited(router.push('/chapter/$chapterId'));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      150,
      scrollable: find.descendant(of: find.byKey(const Key('chapterScroll')), matching: find.byType(Scrollable)),
    );
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('a wrong pick explains and lets the child try again; the right one moves the story on', (tester) async {
    final audio = SilentAudioService();
    await open(tester, 'sakhis-01-bhai-lalo', audio: audio);
    expect(find.text('1/5'), findsOneWidget);
    expect(find.textContaining('Bhai Mardana'), findsOneWidget);

    await tapText(tester, 'Listen');
    expect(audio.played, ['audio/en/sakhis-01-bhai-lalo-s1.mp3']);
    expect(find.text('Narration is coming soon.'), findsOneWidget);

    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    expect(find.text('3/5'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Which food does Guru Ji choose?'), 150, scrollable: _scrollable);

    await tapText(tester, "Malik Bhago's grand feast");
    expect(find.textContaining('Think about how each meal was earned'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(find.text('3/5'), findsOneWidget, reason: 'cannot skip a question');

    await tapText(tester, "Bhai Lalo's simple roti");
    expect(find.textContaining('earned by honest work.'), findsOneWidget);
    await tapText(tester, 'Next');
    expect(find.text('4/5'), findsOneWidget);
  });

  testWidgets('finishing the last scene reports the run', (tester) async {
    final finished = <ChapterRun>[];
    await open(tester, 'sakhis-01-bhai-lalo', finished: finished);
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    await tapText(tester, "Bhai Lalo's simple roti");
    await tapText(tester, 'Next');
    await tapText(tester, 'That the roti was earned honestly');
    await tapText(tester, 'Next');
    expect(find.text('5/5'), findsOneWidget);
    await tapText(tester, 'Finish');
    expect(finished, hasLength(1));
    expect(finished.single.isComplete, isTrue);
    expect(finished.single.mistakes, 0);
  });

  testWidgets('full mode tells the whole sakhi; gentle is the default', (tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      testApp(overrides: [storyPrefsProvider.overrideWithValue(const StoryPrefs(ageMode: AgeMode.full))]),
    );
    await tester.pumpAndSettle();
    unawaited(
      ProviderScope.containerOf(tester.element(find.text('Choose your quest')))
          .read(routerProvider)
          .push('/chapter/sakhis-01-bhai-lalo'),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tapText(tester, 'Next');
    }
    await tapText(tester, "Bhai Lalo's simple roti");
    await tapText(tester, 'Next');
    expect(find.textContaining('Blood drips'), findsOneWidget);
    expect(const StoryPrefs().ageMode, AgeMode.gentle);
    expect(const StoryPrefs().language, StoryLanguage.en);
  });

  testWidgets('a chapter that does not exist says so', (tester) async {
    await open(tester, 'nope');
    expect(find.text('This story is not here yet.'), findsOneWidget);
  });
}
