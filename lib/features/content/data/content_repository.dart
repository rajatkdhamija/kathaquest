import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/content_models.dart';

/// Loads every realm, chapter and card.
abstract interface class ContentRepository {
  Future<ContentLibrary> load();
}

/// Content kinds, matching `assets/content/{kind}.json` and Firestore
/// `content/{kind}/items/{id}`.
abstract final class ContentKinds {
  static const String realms = 'realms';
  static const String chapters = 'chapters';
  static const String cards = 'cards';

  static const List<String> all = [realms, chapters, cards];
}

/// Builds the library. An item that fails to parse (a bad live document) is
/// replaced by its bundled copy from [fallback], or left out if there is none,
/// so one broken document never blocks every story.
///
/// Chapters without an expert review are left out unless [includeUnreviewed]
/// (debug builds), so an unchecked story never reaches children.
ContentLibrary libraryFrom(
  Map<String, List<Json>> raw, {
  Map<String, List<Json>> fallback = const {},
  bool includeUnreviewed = false,
}) {
  List<T> parse<T>(String kind, T Function(Json json) fromJson) {
    final bundled = {for (final item in fallback[kind] ?? const <Json>[]) item['id']: item};
    final items = <T>[];
    for (final item in raw[kind] ?? const <Json>[]) {
      try {
        items.add(fromJson(item));
      } on Object catch (error) {
        debugPrint('Skipping bad $kind item ${item['id']}: $error');
        final backup = bundled[item['id']];
        if (backup == null) continue;
        try {
          items.add(fromJson(backup));
        } on Object {
          // The bundled copy is broken too: leave the item out.
        }
      }
    }
    return items;
  }

  return ContentLibrary(
    realms: parse(ContentKinds.realms, Realm.fromJson),
    chapters: [
      for (final chapter in parse(ContentKinds.chapters, Chapter.fromJson))
        if (includeUnreviewed || chapter.isReviewed) chapter,
    ],
    cards: parse(ContentKinds.cards, CollectibleCard.fromJson),
  );
}

/// Content bundled with the app, so a first launch works offline.
final class BundledContentRepository implements ContentRepository {
  BundledContentRepository({AssetBundle? bundle, this.includeUnreviewed = false}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final bool includeUnreviewed;

  Future<List<Json>> loadKind(String kind) async {
    final text = await _bundle.loadString('assets/content/$kind.json');
    return (jsonDecode(text) as List<dynamic>).map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<Map<String, List<Json>>> loadRaw() async {
    final entries = await Future.wait(ContentKinds.all.map((kind) async => MapEntry(kind, await loadKind(kind))));
    return Map.fromEntries(entries);
  }

  @override
  Future<ContentLibrary> load() async => libraryFrom(await loadRaw(), includeUnreviewed: includeUnreviewed);
}

/// Content from Firestore, so new chapters ship without an app update.
/// Firestore keeps its own offline cache, so after one online launch the live
/// content is available without a connection.
///
/// Firestore documents are laid over the bundled items by id: a live document
/// updates or adds an item, and a bundled item Firestore doesn't have stays.
final class FirestoreContentRepository implements ContentRepository {
  FirestoreContentRepository(
    this._firestore,
    this._bundled, {
    this.includeUnreviewed = false,
    this.timeout = const Duration(seconds: 6),
  });

  final FirebaseFirestore _firestore;
  final BundledContentRepository _bundled;
  final bool includeUnreviewed;
  final Duration timeout;

  Future<List<Json>> _loadLive(String kind) async {
    final items = _firestore.collection('content').doc(kind).collection('items');
    try {
      final snapshot = await items.get().timeout(timeout);
      return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    } on Object {
      try {
        final cached = await items.get(const GetOptions(source: Source.cache));
        return cached.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
      } on Object {
        return const [];
      }
    }
  }

  @override
  Future<ContentLibrary> load() async {
    final bundled = await _bundled.loadRaw();
    final live = await Future.wait(ContentKinds.all.map(_loadLive));
    final merged = {
      for (final (index, kind) in ContentKinds.all.indexed) kind: mergeById(bundled[kind] ?? const [], live[index]),
    };
    return libraryFrom(merged, fallback: bundled, includeUnreviewed: includeUnreviewed);
  }
}

/// Lays [live] items over [bundled] items with the same id, field by field, so
/// a live document that sets only some fields keeps the rest. New ids are added.
List<Json> mergeById(List<Json> bundled, List<Json> live) {
  final merged = {for (final item in bundled) item['id'] as String: item};
  for (final item in live) {
    final id = item['id'];
    if (id is! String) continue;
    merged[id] = {...?merged[id], ...item};
  }
  return merged.values.toList();
}

/// Firestore content needs a signed-in account (see firestore.rules). Until
/// sign-in works this uses the bundled copy, instead of waiting for Firestore
/// requests that will be refused.
final class AccountContentRepository implements ContentRepository {
  AccountContentRepository(this._isSignedIn, {required this.cloud, required this.device});

  final Future<bool> _isSignedIn;
  final ContentRepository cloud;
  final ContentRepository device;

  @override
  Future<ContentLibrary> load() async => await _isSignedIn ? cloud.load() : device.load();
}
