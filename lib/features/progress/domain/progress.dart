import '../../../core/utils/dates.dart';
import '../../content/domain/content_models.dart';
import '../../profile/domain/child_profile.dart';

enum ChapterStatus { started, completed }

/// One chapter's progress for a child.
final class ChapterProgress {
  const ChapterProgress({required this.chapterId, required this.status, required this.scenesDone, this.completedAt});

  factory ChapterProgress.fromJson(String chapterId, Map<String, dynamic> json) => ChapterProgress(
    chapterId: chapterId,
    status: json['status'] == 'completed' ? ChapterStatus.completed : ChapterStatus.started,
    scenesDone: (json['scenesDone'] as num?)?.toInt() ?? 0,
    completedAt: parseDate(json['completedAt']),
  );

  final String chapterId;
  final ChapterStatus status;
  final int scenesDone;
  final DateTime? completedAt;

  bool get isCompleted => status == ChapterStatus.completed;

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'scenesDone': scenesDone,
    if (completedAt != null) 'completedAt': completedAt!.toUtc().toIso8601String(),
  };
}

/// Everything one child has done: chapter progress and cards found.
final class ChildProgress {
  const ChildProgress({this.chapters = const {}, this.cards = const {}});

  final Map<String, ChapterProgress> chapters;

  /// Card id to when it was found.
  final Map<String, DateTime> cards;

  bool isCompleted(String chapterId) => chapters[chapterId]?.isCompleted ?? false;

  bool hasCard(String cardId) => cards.containsKey(cardId);
}

/// What finishing a chapter changed, for the reward screen.
final class ChapterOutcome {
  const ChapterOutcome({
    required this.child,
    required this.progress,
    required this.chapter,
    required this.starsEarned,
    required this.newCard,
  });

  final ChildProfile child;
  final ChapterProgress progress;
  final Chapter chapter;

  /// Stars added now: the chapter's stars the first time, none on a replay.
  final int starsEarned;

  /// The reward card was found for the first time.
  final bool newCard;
}

abstract final class ProgressRules {
  /// Applies a finished chapter. Stars and the card are earned once; a replay
  /// keeps the chapter completed and changes nothing else.
  static ChapterOutcome finish({
    required ChildProfile child,
    required ChildProgress progress,
    required Chapter chapter,
    required DateTime now,
  }) {
    final firstTime = !progress.isCompleted(chapter.id);
    final newCard = !progress.hasCard(chapter.reward.cardId);
    final starsEarned = firstTime ? chapter.reward.stars : 0;
    return ChapterOutcome(
      child: child.copyWith(stars: child.stars + starsEarned),
      progress: ChapterProgress(
        chapterId: chapter.id,
        status: ChapterStatus.completed,
        scenesDone: chapter.scenes.length,
        completedAt: progress.chapters[chapter.id]?.completedAt ?? now,
      ),
      chapter: chapter,
      starsEarned: starsEarned,
      newCard: newCard,
    );
  }
}
