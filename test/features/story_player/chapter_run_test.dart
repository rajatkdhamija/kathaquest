import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/story_player/domain/chapter_run.dart';

void main() {
  late Chapter setu;

  setUpAll(() async {
    final library = await BundledContentRepository(includeUnreviewed: true).load();
    setu = library.chapter('ramayana-04-setu')!;
  });

  int correctIndex(ChapterRun run) => run.scene.choice!.options.indexWhere((option) => option.correct);
  int wrongIndex(ChapterRun run) => run.scene.choice!.options.indexWhere((option) => !option.correct);

  test('a scene with a question waits for the right answer', () {
    var run = ChapterRun(setu);
    expect(run.scene.choice, isNotNull);
    expect(run.canContinue, isFalse);
    expect(run.next(), same(run));

    run = run.pick(wrongIndex(run));
    expect(run.canContinue, isFalse);
    expect(run.mistakes, 1);
    expect(run.lastPick, wrongIndex(run));

    run = run.pick(correctIndex(run));
    expect(run.canContinue, isTrue);
    expect(run.mistakes, 1);
    expect(run.next().sceneIndex, 1);
  });

  test('repeat picks and picks after the answer is found change nothing', () {
    var run = ChapterRun(setu);
    run = run.pick(wrongIndex(run));
    expect(run.pick(wrongIndex(run)), same(run));
    run = run.pick(correctIndex(run));
    expect(run.pick(wrongIndex(run)), same(run));
    expect(run.pick(99), same(run));
  });

  test('a scene without a question can continue straight away', () {
    var run = ChapterRun(setu);
    run = run.pick(correctIndex(run)).next();
    expect(run.scene.choice, isNull);
    expect(run.canContinue, isTrue);
    expect(run.picks, isEmpty);
  });

  test('playing every scene right completes the chapter with no mistakes', () {
    var run = ChapterRun(setu);
    while (!run.isComplete) {
      if (!run.canContinue) run = run.pick(correctIndex(run));
      if (!run.isComplete) run = run.next();
    }
    expect(run.isLastScene, isTrue);
    expect(run.mistakes, 0);
    expect(run.scenesDone, setu.scenes.length);
    expect(run.next(), same(run));
  });
}
