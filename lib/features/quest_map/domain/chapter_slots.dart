import '../../content/domain/content_models.dart';
import '../../paywall/domain/access.dart';
import '../../progress/domain/progress.dart';

enum SlotState {
  done,

  /// The first chapter the child can play and has not finished.
  upNext,

  /// Playable, not finished, after the up-next one.
  open,

  /// Needs the realm's epic pack or all access.
  locked,

  /// Planned but not published yet.
  comingSoon,
}

/// One row in a realm's chapter list.
final class ChapterSlot {
  const ChapterSlot({required this.order, required this.state, this.chapter});

  final int order;
  final SlotState state;
  final Chapter? chapter;
}

abstract final class ChapterSlots {
  /// Rows 1 to the realm's planned chapter count (or more, if more are
  /// published), each with its state.
  static List<ChapterSlot> of({
    required Realm realm,
    required List<Chapter> chapters,
    required ChildProgress progress,
    required Access access,
  }) {
    final byOrder = {for (final chapter in chapters) chapter.order: chapter};
    final last = [realm.plannedChapters, ...byOrder.keys].fold(0, (max, order) => order > max ? order : max);
    final slots = <ChapterSlot>[];
    var upNextFound = false;
    for (var order = 1; order <= last; order++) {
      final chapter = byOrder[order];
      final SlotState state;
      if (chapter == null) {
        state = SlotState.comingSoon;
      } else if (progress.isCompleted(chapter.id)) {
        state = SlotState.done;
      } else if (!access.canPlay(chapter)) {
        state = SlotState.locked;
      } else if (upNextFound) {
        state = SlotState.open;
      } else {
        upNextFound = true;
        state = SlotState.upNext;
      }
      slots.add(ChapterSlot(order: order, state: state, chapter: chapter));
    }
    return slots;
  }

  /// "4 of 6 chapters": finished chapters out of the planned total.
  static ({int done, int total}) count(Realm realm, List<Chapter> chapters, ChildProgress progress) {
    final done = chapters.where((chapter) => progress.isCompleted(chapter.id)).length;
    final total = realm.plannedChapters > chapters.length ? realm.plannedChapters : chapters.length;
    return (done: done, total: total);
  }
}
