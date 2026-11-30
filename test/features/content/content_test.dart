import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/core/theme/app_text.dart';
import 'package:kathaquest/features/content/data/content_repository.dart';
import 'package:kathaquest/features/content/domain/content_models.dart';

void main() {
  late ContentLibrary library;

  setUpAll(() async => library = await BundledContentRepository(includeUnreviewed: true).load());

  group('bundled content', () {
    test('has the realms in order and the two seed chapters', () {
      expect(library.realms.map((realm) => realm.id), ['ramayana', 'mahabharata', 'sakhis', 'panchatantra', 'jataka']);
      expect(library.chapters.map((chapter) => chapter.id), ['sakhis-01-bhai-lalo', 'ramayana-04-setu']);
      expect(library.chapter('ramayana-04-setu')!.scenes[3].text.en, contains('squirrel'));
    });

    test('every chapter has 3 to 5 scenes, a known realm and a reward card that exists', () {
      for (final chapter in library.chapters) {
        expect(chapter.scenes.length, inInclusiveRange(3, 5), reason: chapter.id);
        expect(library.realm(chapter.realmId), isNotNull, reason: chapter.id);
        expect(library.card(chapter.reward.cardId)?.realmId, chapter.realmId, reason: chapter.id);
        expect(chapter.reward.stars, greaterThan(0), reason: chapter.id);
        expect(chapter.scenes.map((scene) => scene.id).toSet(), hasLength(chapter.scenes.length), reason: chapter.id);
      }
    });

    test('every choice has exactly one right answer and feedback on every option', () {
      for (final chapter in library.chapters) {
        for (final scene in chapter.scenes) {
          final choice = scene.choice;
          if (choice == null) continue;
          expect(choice.options.where((option) => option.correct), hasLength(1), reason: '${chapter.id}/${scene.id}');
          for (final option in choice.options) {
            expect(option.feedback.en, isNotEmpty, reason: '${chapter.id}/${scene.id}');
          }
        }
      }
    });

    test('scene text never repeats its question, so it is not read twice', () {
      for (final chapter in library.chapters) {
        for (final scene in chapter.scenes) {
          final question = scene.choice?.question.en;
          if (question == null) continue;
          expect(scene.text.en, isNot(contains(question)), reason: '${chapter.id}/${scene.id}');
          expect(scene.text.en.trimRight().endsWith('?'), isFalse, reason: '${chapter.id}/${scene.id}');
        }
      }
    });

    test('every scene has narration in every language, bundled with the app', () async {
      final manifest = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
      for (final chapter in library.chapters) {
        for (final scene in chapter.scenes) {
          for (final mode in AgeMode.values) {
            for (final language in StoryLanguage.values) {
              final path = scene.audioFor(mode).values[language.name];
              expect(path, isNotNull, reason: '${chapter.id}/${scene.id} ${mode.name} ${language.name}');
              expect(manifest, contains('assets/$path'));
            }
          }
          expect(scene.audioGentle.isEmpty, scene.textGentle.isEmpty, reason: '${chapter.id}/${scene.id}');
        }
      }
    });

    test('content waits for sign-in before using Firestore', () async {
      final device = BundledContentRepository(includeUnreviewed: true);
      final offline = AccountContentRepository(Future.value(false), cloud: _Throwing(), device: device);
      expect((await offline.load()).chapters, hasLength(2));
    });

    test('every story text is in English, Hindi and Punjabi', () {
      for (final chapter in library.chapters) {
        final texts = <String, LocalizedText>{
          'title': chapter.title,
          'value': chapter.reward.value.name,
          'meaning': chapter.reward.value.meaning,
          'talk': chapter.reward.talkPrompt,
          for (final scene in chapter.scenes) ...{
            '${scene.id}.text': scene.text,
            if (!scene.textGentle.isEmpty) '${scene.id}.gentle': scene.textGentle,
            if (scene.choice case final choice?) ...{
              '${scene.id}.question': choice.question,
              for (final (index, option) in choice.options.indexed) ...{
                '${scene.id}.option$index': option.text,
                '${scene.id}.feedback$index': option.feedback,
              },
            },
          },
        };
        for (final MapEntry(key: field, value: text) in texts.entries) {
          for (final language in StoryLanguage.values) {
            expect(text.has(language), isTrue, reason: '${chapter.id} $field ${language.name}');
          }
        }
      }
    });

    test('the first chapter of a realm is free', () {
      for (final realm in library.realms) {
        final first = library.chaptersOf(realm.id).firstOrNull;
        if (first != null && first.order == 1) expect(first.isFree, isTrue, reason: first.id);
      }
      expect(library.chapter('ramayana-04-setu')!.isFree, isFalse);
    });

    test('no story text in the sakhis names a Guru without "Ji"', () {
      // Narration refers to Guru Ji respectfully.
      final bare = RegExp(r'\bGuru Nanak(?! Dev Ji)|\bGuru(?! (Ji|Nanak|Drona))');
      for (final chapter in library.chaptersOf('sakhis')) {
        for (final scene in chapter.scenes) {
          for (final text in [scene.text.en, scene.textGentle.en, ?scene.choice?.question.en]) {
            expect(bare.hasMatch(text), isFalse, reason: '${chapter.id}/${scene.id}: $text');
          }
        }
      }
    });

    test('gentle mode uses the softer telling when a scene has one', () {
      final scene = library.chapter('sakhis-01-bhai-lalo')!.scenes[3];
      expect(scene.textFor(AgeMode.full).en, contains('Blood'));
      expect(scene.textFor(AgeMode.gentle).en, isNot(contains('Blood')));
      final plain = library.chapter('sakhis-01-bhai-lalo')!.scenes[0];
      expect(plain.textFor(AgeMode.gentle), same(plain.text));
    });

    test('the seed script uploads every kind the app reads', () {
      final script = File('tool/seed/seed_firestore.mjs').readAsStringSync();
      for (final kind in ContentKinds.all) {
        expect(script, contains("'$kind'"));
      }
    });
  });

  group('review gate', () {
    test('release builds hide chapters without an expert review', () async {
      final released = await BundledContentRepository().load();
      expect(released.chapters, isEmpty);
      expect(released.realms, hasLength(5));
    });

    test('a reviewed chapter is shown', () async {
      final raw = await BundledContentRepository().loadRaw();
      final chapters = raw[ContentKinds.chapters]!;
      chapters.first = {...chapters.first, 'reviewedBy': 'Expert', 'reviewedOn': '2026-12-01'};
      expect(libraryFrom(raw).chapters.map((chapter) => chapter.id), [chapters.first['id']]);
    });
  });

  group('parsing', () {
    test('missing translations fall back to English', () {
      final text = LocalizedText.fromJson({'en': 'Seva', 'hi': 'सेवा'});
      expect(text.of(StoryLanguage.hi), 'सेवा');
      expect(text.of(StoryLanguage.pa), 'Seva');
      expect(text.has(StoryLanguage.pa), isFalse);
    });

    test('a choice without exactly one right answer is rejected', () {
      Json option(bool correct) => {
        'text': {'en': 'x'},
        'correct': correct,
        'feedback': {'en': 'y'},
      };
      expect(
        () => StoryChoice.fromJson({
          'question': {'en': 'q'},
          'options': [option(false), option(false)],
        }),
        throwsFormatException,
      );
      expect(
        () => StoryChoice.fromJson({
          'question': {'en': 'q'},
          'options': [option(true), option(true)],
        }),
        throwsFormatException,
      );
    });

    test('a broken live chapter falls back to its bundled copy', () async {
      final bundled = await BundledContentRepository().loadRaw();
      final live = {
        ContentKinds.chapters: [
          {'id': 'ramayana-04-setu', 'scenes': 'not a list'},
          {'id': 'brand-new', 'title': 'no English'},
        ],
      };
      final merged = {for (final kind in ContentKinds.all) kind: mergeById(bundled[kind]!, live[kind] ?? const [])};
      final result = libraryFrom(merged, fallback: bundled, includeUnreviewed: true);
      expect(result.chapter('ramayana-04-setu')?.scenes, hasLength(5));
      expect(result.chapter('brand-new'), isNull);
    });

    test('live fields override bundled ones and keep the rest', () {
      final merged = mergeById(
        [
          {'id': 'a', 'x': 1, 'y': 2},
        ],
        [
          {'id': 'a', 'y': 3},
          {'id': 'b', 'x': 4},
        ],
      );
      expect(
        jsonEncode(merged),
        jsonEncode([
          {'id': 'a', 'x': 1, 'y': 3},
          {'id': 'b', 'x': 4},
        ]),
      );
    });
  });
}

final class _Throwing implements ContentRepository {
  @override
  Future<ContentLibrary> load() => throw StateError('Firestore should not be used before sign-in');
}
