import '../../content/domain/content_models.dart';

/// Where a child is in a chapter and what they have picked in the current
/// scene. Immutable: every action returns the next run.
///
/// A wrong pick never changes the story. It shows its explanation and the
/// child picks again; only the right answer lets the story continue.
final class ChapterRun {
  const ChapterRun(this.chapter, {this.sceneIndex = 0, this.picks = const [], this.mistakes = 0});

  final Chapter chapter;
  final int sceneIndex;

  /// Options picked in the current scene, in order.
  final List<int> picks;

  /// Wrong picks across the whole chapter.
  final int mistakes;

  Scene get scene => chapter.scenes[sceneIndex];

  bool get isLastScene => sceneIndex == chapter.scenes.length - 1;

  /// The option picked most recently in this scene, if any.
  int? get lastPick => picks.lastOrNull;

  /// The scene has no question, or its right answer was found.
  bool get canContinue {
    final choice = scene.choice;
    return choice == null || picks.any((index) => choice.options[index].correct);
  }

  /// Picks [option] in the current scene. Ignored once the answer is found or
  /// when the option was already tried.
  ChapterRun pick(int option) {
    final choice = scene.choice;
    if (choice == null || canContinue || picks.contains(option) || option < 0 || option >= choice.options.length) {
      return this;
    }
    final wrong = !choice.options[option].correct;
    return ChapterRun(chapter, sceneIndex: sceneIndex, picks: [...picks, option], mistakes: mistakes + (wrong ? 1 : 0));
  }

  /// Moves to the next scene. Only allowed once [canContinue].
  ChapterRun next() {
    if (!canContinue || isLastScene) return this;
    return ChapterRun(chapter, sceneIndex: sceneIndex + 1, mistakes: mistakes);
  }

  /// Number of scenes passed, counting the current one once it can continue.
  int get scenesDone => sceneIndex + (canContinue ? 1 : 0);

  /// The chapter is complete: last scene, answered.
  bool get isComplete => isLastScene && canContinue;
}
