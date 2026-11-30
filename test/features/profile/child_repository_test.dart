import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/core/storage/key_value_store.dart';
import 'package:kathaquest/core/theme/app_text.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';
import 'package:kathaquest/features/profile/data/child_repository.dart';
import 'package:kathaquest/features/profile/domain/child_profile.dart';
import 'package:kathaquest/features/progress/domain/progress.dart';

const ChildProfile child = ChildProfile(id: 'c1', name: 'Aarav', ageMode: AgeMode.full, language: StoryLanguage.pa);

final ChapterProgress done = ChapterProgress(
  chapterId: 'ch',
  status: ChapterStatus.completed,
  scenesDone: 5,
  completedAt: DateTime.utc(2026, 12),
);

void main() {
  test('profiles, progress and cards survive a restart on the device', () async {
    final store = MemoryStore();
    final first = LocalChildRepository(store);
    await first.saveChild(child.copyWith(stars: 40, hiddenRealms: {'mahabharata'}));
    await first.saveChapter('c1', done);
    await first.saveCard('c1', 'gilhari', DateTime.utc(2026, 12));

    final again = LocalChildRepository(store);
    final loaded = (await again.loadChildren()).single;
    expect(loaded.name, 'Aarav');
    expect(loaded.ageMode, AgeMode.full);
    expect(loaded.language, StoryLanguage.pa);
    expect(loaded.stars, 40);
    expect(loaded.hiddenRealms, {'mahabharata'});
    final progress = await again.loadProgress('c1');
    expect(progress.isCompleted('ch'), isTrue);
    expect(progress.cards['gilhari'], DateTime.utc(2026, 12));
  });

  test('a new install brings the cloud copy down once', () async {
    final cloud = LocalChildRepository(MemoryStore());
    await cloud.saveChild(child);
    await cloud.saveChapter('c1', done);
    final local = LocalChildRepository(MemoryStore());
    final synced = SyncedChildRepository(local, Future.value(cloud));

    expect((await synced.loadChildren()).single.id, 'c1');
    expect((await synced.loadProgress('c1')).isCompleted('ch'), isTrue);
    expect((await local.loadChildren()).single.id, 'c1', reason: 'copied to the device');
  });

  test('writes reach the device even when the cloud is unavailable', () async {
    final local = LocalChildRepository(MemoryStore());
    final synced = SyncedChildRepository(local, Future.value(_BrokenRepository()));
    await synced.saveChild(child);
    await synced.saveChapter('c1', done);
    expect(await local.loadChildren(), hasLength(1));
    expect((await local.loadProgress('c1')).isCompleted('ch'), isTrue);
    expect(await synced.loadChildren(), hasLength(1));
  });

  test('levels go up every 100 stars', () {
    expect(child.level, 1);
    expect(child.copyWith(stars: 99).level, 1);
    expect(child.copyWith(stars: 140).level, 2);
    expect(child.copyWith(stars: 140).levelProgress, closeTo(0.4, 1e-9));
  });
}

final class _BrokenRepository implements ChildRepository {
  @override
  Future<List<ChildProfile>> loadChildren() => Future.error(StateError('offline'));

  @override
  Future<ChildProgress> loadProgress(String childId) => Future.error(StateError('offline'));

  @override
  Future<void> saveCard(String childId, String cardId, DateTime foundAt) => Future.error(StateError('offline'));

  @override
  Future<void> saveChapter(String childId, ChapterProgress progress) => Future.error(StateError('offline'));

  @override
  Future<void> saveChild(ChildProfile child) => Future.error(StateError('offline'));
}
