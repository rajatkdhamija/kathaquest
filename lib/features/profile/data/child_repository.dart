import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/dates.dart';
import '../../progress/domain/progress.dart';
import '../domain/child_profile.dart';

/// Child profiles, chapter progress and found cards.
abstract interface class ChildRepository {
  Future<List<ChildProfile>> loadChildren();

  Future<void> saveChild(ChildProfile child);

  Future<ChildProgress> loadProgress(String childId);

  Future<void> saveChapter(String childId, ChapterProgress progress);

  Future<void> saveCard(String childId, String cardId, DateTime foundAt);
}

/// On-device storage. Always written first, so the app works offline and
/// without Firebase.
final class LocalChildRepository implements ChildRepository {
  LocalChildRepository(this._store);

  static const String childrenKey = 'children.v1';

  static String progressKey(String childId) => 'progress.v1.$childId';

  final KeyValueStore _store;

  @override
  Future<List<ChildProfile>> loadChildren() async {
    final list = _store.getJson(childrenKey)?['children'] as List<dynamic>? ?? const [];
    return [
      for (final item in list.whereType<Map<dynamic, dynamic>>())
        ChildProfile.fromJson(item['id'] as String? ?? '', Map<String, dynamic>.from(item)),
    ].where((child) => child.id.isNotEmpty).toList();
  }

  @override
  Future<void> saveChild(ChildProfile child) async {
    final children = await loadChildren();
    final index = children.indexWhere((existing) => existing.id == child.id);
    if (index == -1) {
      children.add(child);
    } else {
      children[index] = child;
    }
    await _store.setJson(childrenKey, {
      'children': [
        for (final child in children) {'id': child.id, ...child.toJson()},
      ],
    });
  }

  Map<String, dynamic> _raw(String childId) => _store.getJson(progressKey(childId)) ?? {};

  @override
  Future<ChildProgress> loadProgress(String childId) async {
    final raw = _raw(childId);
    final chapters = Map<String, dynamic>.from(raw['chapters'] as Map? ?? const {});
    final cards = Map<String, dynamic>.from(raw['cards'] as Map? ?? const {});
    return ChildProgress(
      chapters: {
        for (final MapEntry(:key, :value) in chapters.entries)
          if (value is Map) key: ChapterProgress.fromJson(key, Map<String, dynamic>.from(value)),
      },
      cards: {for (final MapEntry(:key, :value) in cards.entries) key: ?parseDate(value)},
    );
  }

  @override
  Future<void> saveChapter(String childId, ChapterProgress progress) async {
    final raw = _raw(childId);
    await _store.setJson(progressKey(childId), {
      ...raw,
      'chapters': {...?(raw['chapters'] as Map?)?.cast<String, dynamic>(), progress.chapterId: progress.toJson()},
    });
  }

  @override
  Future<void> saveCard(String childId, String cardId, DateTime foundAt) async {
    final raw = _raw(childId);
    await _store.setJson(progressKey(childId), {
      ...raw,
      'cards': {...?(raw['cards'] as Map?)?.cast<String, dynamic>(), cardId: foundAt.toUtc().toIso8601String()},
    });
  }
}

/// `users/{uid}/children/{childId}` with `progress/{chapterId}` and
/// `cards/{cardId}` under each child.
final class FirestoreChildRepository implements ChildRepository {
  FirestoreChildRepository(this._firestore, this._uid);

  final FirebaseFirestore _firestore;
  final String _uid;

  CollectionReference<Map<String, dynamic>> get _children =>
      _firestore.collection('users').doc(_uid).collection('children');

  @override
  Future<List<ChildProfile>> loadChildren() async {
    final snapshot = await _children.get();
    return [for (final doc in snapshot.docs) ChildProfile.fromJson(doc.id, doc.data())];
  }

  @override
  Future<void> saveChild(ChildProfile child) => _children.doc(child.id).set(child.toJson());

  @override
  Future<ChildProgress> loadProgress(String childId) async {
    final results = await Future.wait([
      _children.doc(childId).collection('progress').get(),
      _children.doc(childId).collection('cards').get(),
    ]);
    return ChildProgress(
      chapters: {for (final doc in results[0].docs) doc.id: ChapterProgress.fromJson(doc.id, doc.data())},
      cards: {for (final doc in results[1].docs) doc.id: ?parseDate(doc.data()['foundAt'])},
    );
  }

  @override
  Future<void> saveChapter(String childId, ChapterProgress progress) =>
      _children.doc(childId).collection('progress').doc(progress.chapterId).set(progress.toJson());

  @override
  Future<void> saveCard(String childId, String cardId, DateTime foundAt) =>
      _children.doc(childId).collection('cards').doc(cardId).set({'foundAt': foundAt.toUtc().toIso8601String()});
}

/// Device first, cloud copy behind it. Reads come from the device; writes go
/// to the device, then to the cloud without waiting (Firestore queues them
/// offline). On a new install the cloud copy is brought down once.
final class SyncedChildRepository implements ChildRepository {
  SyncedChildRepository(this._local, this._remote, {this.timeout = const Duration(seconds: 6)});

  final LocalChildRepository _local;
  final Future<ChildRepository?> _remote;
  final Duration timeout;

  Future<ChildRepository?> get _cloud => _remote.timeout(timeout, onTimeout: () => null);

  void _mirror(Future<void> Function(ChildRepository remote) write) {
    unawaited(
      _remote
          .then((remote) async {
            if (remote != null) await write(remote);
          })
          .catchError((Object error) => debugPrint('Cloud copy will catch up later: $error')),
    );
  }

  @override
  Future<List<ChildProfile>> loadChildren() async {
    final local = await _local.loadChildren();
    if (local.isNotEmpty) return local;
    try {
      final remote = await (await _cloud)?.loadChildren().timeout(timeout);
      for (final child in remote ?? const <ChildProfile>[]) {
        await _local.saveChild(child);
      }
      return remote ?? local;
    } on Object catch (error) {
      debugPrint('No cloud profiles: $error');
      return local;
    }
  }

  @override
  Future<void> saveChild(ChildProfile child) async {
    await _local.saveChild(child);
    _mirror((remote) => remote.saveChild(child));
  }

  @override
  Future<ChildProgress> loadProgress(String childId) async {
    final local = await _local.loadProgress(childId);
    if (local.chapters.isNotEmpty || local.cards.isNotEmpty) return local;
    try {
      final remote = await (await _cloud)?.loadProgress(childId).timeout(timeout);
      if (remote == null) return local;
      for (final chapter in remote.chapters.values) {
        await _local.saveChapter(childId, chapter);
      }
      for (final MapEntry(:key, :value) in remote.cards.entries) {
        await _local.saveCard(childId, key, value);
      }
      return remote;
    } on Object catch (error) {
      debugPrint('No cloud progress: $error');
      return local;
    }
  }

  @override
  Future<void> saveChapter(String childId, ChapterProgress progress) async {
    await _local.saveChapter(childId, progress);
    _mirror((remote) => remote.saveChapter(childId, progress));
  }

  @override
  Future<void> saveCard(String childId, String cardId, DateTime foundAt) async {
    await _local.saveCard(childId, cardId, foundAt);
    _mirror((remote) => remote.saveCard(childId, cardId, foundAt));
  }
}
