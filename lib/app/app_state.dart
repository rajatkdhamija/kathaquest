import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_text.dart';
import '../core/utils/ids.dart';
import '../features/content/domain/content_models.dart';
import '../features/paywall/domain/access.dart';
import '../features/profile/domain/child_profile.dart';
import '../features/progress/domain/progress.dart';
import 'providers.dart';

/// Which child is using the app on this device.
final activeChildIdProvider = NotifierProvider<ActiveChildController, String?>(ActiveChildController.new);

final class ActiveChildController extends Notifier<String?> {
  static const String _key = 'activeChildId';

  @override
  String? build() => ref.watch(keyValueStoreProvider).getString(_key);

  Future<void> select(String childId) async {
    state = childId;
    await ref.read(keyValueStoreProvider).setString(_key, childId);
  }
}

final childrenProvider = AsyncNotifierProvider<ChildrenController, List<ChildProfile>>(ChildrenController.new);

final class ChildrenController extends AsyncNotifier<List<ChildProfile>> {
  static const int maxChildren = 3;

  @override
  Future<List<ChildProfile>> build() => ref.watch(childRepositoryProvider).loadChildren();

  Future<ChildProfile> add({required String name, required AgeMode ageMode, required StoryLanguage language}) async {
    final child = ChildProfile(id: newId(), name: name.trim(), ageMode: ageMode, language: language);
    await ref.read(childRepositoryProvider).saveChild(child);
    state = AsyncData([...?state.value, child]);
    await ref.read(activeChildIdProvider.notifier).select(child.id);
    return child;
  }

  Future<void> save(ChildProfile child) async {
    await ref.read(childRepositoryProvider).saveChild(child);
    state = AsyncData([
      for (final existing in state.value ?? const <ChildProfile>[]) existing.id == child.id ? child : existing,
    ]);
  }
}

/// The child using the app, or null before onboarding.
final activeChildProvider = Provider<ChildProfile?>((ref) {
  final children = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
  if (children.isEmpty) return null;
  final activeId = ref.watch(activeChildIdProvider);
  return children.firstWhere((child) => child.id == activeId, orElse: () => children.first);
});

/// How stories are told to the child on this device: age mode and narration
/// language, from the child profile.
final class StoryPrefs {
  const StoryPrefs({this.ageMode = AgeMode.gentle, this.language = StoryLanguage.en});

  final AgeMode ageMode;
  final StoryLanguage language;
}

final storyPrefsProvider = Provider<StoryPrefs>((ref) {
  final child = ref.watch(activeChildProvider);
  return child == null ? const StoryPrefs() : StoryPrefs(ageMode: child.ageMode, language: child.language);
});

/// The active child's chapters and cards.
final progressProvider = AsyncNotifierProvider<ProgressController, ChildProgress>(ProgressController.new);

final class ProgressController extends AsyncNotifier<ChildProgress> {
  @override
  Future<ChildProgress> build() async {
    final childId = ref.watch(activeChildProvider.select((child) => child?.id));
    if (childId == null) return const ChildProgress();
    return ref.watch(childRepositoryProvider).loadProgress(childId);
  }

  /// Saves the place reached in a chapter that is not finished yet.
  Future<void> saveScene(Chapter chapter, int scenesDone) async {
    final child = ref.read(activeChildProvider);
    final progress = state.value;
    if (child == null || progress == null || progress.isCompleted(chapter.id)) return;
    final item = ChapterProgress(chapterId: chapter.id, status: ChapterStatus.started, scenesDone: scenesDone);
    state = AsyncData(ChildProgress(chapters: {...progress.chapters, chapter.id: item}, cards: progress.cards));
    await ref.read(childRepositoryProvider).saveChapter(child.id, item);
  }

  /// Saves a finished chapter: completed, stars, and the reward card.
  Future<ChapterOutcome?> finish(Chapter chapter) async {
    final child = ref.read(activeChildProvider);
    if (child == null) return null;
    final progress = state.value ?? await future;
    final now = ref.read(clockProvider)();
    final outcome = ProgressRules.finish(child: child, progress: progress, chapter: chapter, now: now);
    final repository = ref.read(childRepositoryProvider);
    await repository.saveChapter(child.id, outcome.progress);
    final cardId = chapter.reward.cardId;
    if (outcome.newCard) await repository.saveCard(child.id, cardId, now);
    state = AsyncData(
      ChildProgress(
        chapters: {...progress.chapters, chapter.id: outcome.progress},
        cards: {...progress.cards, if (outcome.newCard) cardId: now},
      ),
    );
    if (outcome.starsEarned > 0) await ref.read(childrenProvider.notifier).save(outcome.child);
    return outcome;
  }
}

/// The last chapter finished, for the reward screen.
final lastOutcomeProvider = NotifierProvider<LastOutcomeController, ChapterOutcome?>(LastOutcomeController.new);

final class LastOutcomeController extends Notifier<ChapterOutcome?> {
  @override
  ChapterOutcome? build() => null;

  void show(ChapterOutcome outcome) => state = outcome;
}

/// What the family has bought. Treats "still loading" as nothing bought.
final accessProvider = Provider<Access>((ref) => Access(ref.watch(entitlementsProvider).value ?? const {}));

final entitlementsProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(purchasesServiceProvider).watchEntitlements(),
);

/// Realms the active child sees: not hidden by a parent.
final visibleRealmsProvider = Provider<List<Realm>>((ref) {
  final library = ref.watch(contentProvider).value;
  final child = ref.watch(activeChildProvider);
  if (library == null) return const [];
  return [
    for (final realm in library.realms)
      if (child == null || child.shows(realm.id)) realm,
  ];
});

/// When the parent gate was last passed. The parent area locks again after a
/// few minutes, when the app goes to the background, and when the parent
/// leaves the Parent tab. Purchases and external links always ask again.
final parentGateProvider = NotifierProvider<ParentGateController, DateTime?>(ParentGateController.new);

final class ParentGateController extends Notifier<DateTime?> {
  static const Duration unlockWindow = Duration(minutes: 5);

  Timer? _expiry;

  @override
  DateTime? build() {
    final lifecycle = AppLifecycleListener(onHide: lock);
    ref.onDispose(() {
      _expiry?.cancel();
      lifecycle.dispose();
    });
    return null;
  }

  void unlock() {
    _expiry?.cancel();
    _expiry = Timer(unlockWindow, lock);
    state = ref.read(clockProvider)();
  }

  void lock() {
    if (state == null && _expiry == null) return;
    _expiry?.cancel();
    _expiry = null;
    state = null;
  }

  bool get isUnlocked {
    final unlockedAt = state;
    return unlockedAt != null && ref.read(clockProvider)().difference(unlockedAt) < unlockWindow;
  }
}
