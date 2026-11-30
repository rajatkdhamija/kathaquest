/// Story content. Each type mirrors a Firestore document under
/// `content/{kind}/items/{id}` and its bundled copy in `assets/content/`.
/// Stories are data: no story text lives in widgets.
library;

import '../../../core/theme/app_text.dart';

typedef Json = Map<String, dynamic>;

String _string(Json json, String key, [String fallback = '']) => json[key] as String? ?? fallback;

String? _optionalString(Json json, String key) {
  final value = json[key];
  return value is String && value.isNotEmpty ? value : null;
}

int _int(Json json, String key, [int fallback = 0]) => (json[key] as num?)?.toInt() ?? fallback;

bool _bool(Json json, String key) => json[key] as bool? ?? false;

Json? _map(Json json, String key) {
  final value = json[key];
  return value is Map ? Map<String, dynamic>.from(value) : null;
}

List<Json> _list(Json json, String key) =>
    (json[key] as List<dynamic>? ?? const []).map((item) => Map<String, dynamic>.from(item as Map)).toList();

/// Age modes. Gentle (5–7) tells battles and deaths without showing them.
enum AgeMode {
  gentle,
  full;

  static AgeMode? parse(Object? value) => values.where((mode) => mode.name == value).firstOrNull;
}

/// Text in each narration language, keyed by language code (`en`, `hi`, `pa`).
/// English is always present; a missing translation falls back to it.
final class LocalizedText {
  const LocalizedText(this.values);

  factory LocalizedText.fromJson(Object? json) => LocalizedText({
    if (json is Map)
      for (final MapEntry(:key, :value) in json.entries)
        if (key is String && value is String && value.isNotEmpty) key: value,
  });

  final Map<String, String> values;

  bool get isEmpty => values['en'] == null;

  /// The text in [language], or in English when there is no translation yet.
  String of(StoryLanguage language) => values[language.name] ?? values['en'] ?? '';

  /// Whether [language] has its own text (not the English fallback).
  bool has(StoryLanguage language) => values.containsKey(language.name);

  String get en => of(StoryLanguage.en);
}

LocalizedText _text(Json json, String key, {bool required = true}) {
  final text = LocalizedText.fromJson(json[key]);
  if (required && text.isEmpty) throw FormatException('Missing English "$key"');
  return text;
}

/// One epic or collection: Ramayana, Mahabharata, Sakhis of Guru Nanak Dev Ji.
final class Realm {
  const Realm({
    required this.id,
    required this.order,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.plannedChapters,
    required this.isComingSoon,
  });

  factory Realm.fromJson(Json json) => Realm(
    id: _string(json, 'id'),
    order: _int(json, 'order'),
    title: _text(json, 'title'),
    subtitle: _text(json, 'subtitle', required: false),
    icon: _string(json, 'icon'),
    color: _string(json, 'color', '#F1F6F5'),
    plannedChapters: _int(json, 'plannedChapters'),
    isComingSoon: _bool(json, 'isComingSoon'),
  );

  final String id;
  final int order;
  final LocalizedText title;
  final LocalizedText subtitle;

  /// Name of the realm's icon (`bow`, `wheel`, `fields`).
  final String icon;

  /// Icon tile background, `#RRGGBB`.
  final String color;

  /// Chapters the realm will have once complete, so the list can show
  /// chapters still to come as locked.
  final int plannedChapters;

  final bool isComingSoon;

  /// The RevenueCat entitlement for this realm's epic pack.
  String get entitlement => id;
}

/// One answer to a scene's question.
final class ChoiceOption {
  const ChoiceOption({required this.text, required this.correct, required this.feedback});

  factory ChoiceOption.fromJson(Json json) =>
      ChoiceOption(text: _text(json, 'text'), correct: _bool(json, 'correct'), feedback: _text(json, 'feedback'));

  final LocalizedText text;

  /// True for the pick that follows the original story.
  final bool correct;

  /// Shown after the pick: a kind explanation for a wrong one.
  final LocalizedText feedback;
}

/// A question in a scene. A wrong pick never changes the story: the child
/// reads why and tries again.
final class StoryChoice {
  const StoryChoice({required this.question, required this.options});

  factory StoryChoice.fromJson(Json json) {
    final options = _list(json, 'options').map(ChoiceOption.fromJson).toList();
    // A choice with no right answer would trap the child in the scene.
    if (options.length < 2 || options.where((option) => option.correct).length != 1) {
      throw const FormatException('A choice needs at least 2 options and exactly 1 correct one');
    }
    return StoryChoice(question: _text(json, 'question'), options: options);
  }

  final LocalizedText question;
  final List<ChoiceOption> options;
}

final class Scene {
  const Scene({
    required this.id,
    required this.art,
    required this.artState,
    required this.audio,
    this.audioGentle = const LocalizedText({}),
    this.image,
    required this.text,
    required this.textGentle,
    this.choice,
  });

  factory Scene.fromJson(Json json) {
    final choice = _map(json, 'choice');
    return Scene(
      id: _string(json, 'id'),
      art: _string(json, 'art'),
      artState: _optionalString(json, 'artState'),
      image: _optionalString(json, 'image'),
      audio: _text(json, 'audio', required: false),
      audioGentle: _text(json, 'audioGentle', required: false),
      text: _text(json, 'text'),
      textGentle: _text(json, 'textGentle', required: false),
      choice: choice == null ? null : StoryChoice.fromJson(choice),
    );
  }

  final String id;

  /// Rive file (or image) for the scene, and the state to play in it.
  final String art;
  final String? artState;

  /// A still picture (bundled `assets/...svg`) shown until the Rive scene exists.
  final String? image;

  /// Narration audio paths per language (bundled under `assets/`).
  final LocalizedText audio;

  /// Narration of [textGentle], when the scene has one.
  final LocalizedText audioGentle;

  final LocalizedText text;

  /// A softer telling for gentle mode, when the full text shows something
  /// gentle mode only tells. Empty when [text] suits both modes.
  final LocalizedText textGentle;

  final StoryChoice? choice;

  LocalizedText textFor(AgeMode mode) => mode == AgeMode.gentle && !textGentle.isEmpty ? textGentle : text;

  LocalizedText audioFor(AgeMode mode) => mode == AgeMode.gentle && !audioGentle.isEmpty ? audioGentle : audio;
}

/// The value a chapter teaches, shown as a badge on the reward screen.
final class StoryValue {
  const StoryValue({required this.name, required this.meaning});

  factory StoryValue.fromJson(Json json) => StoryValue(name: _text(json, 'name'), meaning: _text(json, 'meaning'));

  final LocalizedText name;
  final LocalizedText meaning;
}

final class ChapterReward {
  const ChapterReward({required this.cardId, required this.value, required this.talkPrompt, required this.stars});

  factory ChapterReward.fromJson(Json json) => ChapterReward(
    cardId: _string(json, 'cardId'),
    value: StoryValue.fromJson(_map(json, 'value') ?? const {}),
    talkPrompt: _text(json, 'talkPrompt'),
    stars: _int(json, 'stars'),
  );

  final String cardId;
  final StoryValue value;

  /// "Talk about it tonight": a question for the family.
  final LocalizedText talkPrompt;
  final int stars;
}

final class Chapter {
  const Chapter({
    required this.id,
    required this.realmId,
    required this.order,
    required this.title,
    required this.isFree,
    required this.ageModes,
    required this.reviewedBy,
    required this.reviewedOn,
    required this.scenes,
    required this.reward,
  });

  factory Chapter.fromJson(Json json) {
    final scenes = _list(json, 'scenes').map(Scene.fromJson).toList();
    if (scenes.isEmpty) throw const FormatException('A chapter needs scenes');
    final modes = (json['ageModes'] as List<dynamic>? ?? const []).map(AgeMode.parse).nonNulls.toSet();
    return Chapter(
      id: _string(json, 'id'),
      realmId: _string(json, 'realmId'),
      order: _int(json, 'order'),
      title: _text(json, 'title'),
      isFree: _bool(json, 'isFree'),
      ageModes: modes.isEmpty ? AgeMode.values.toSet() : modes,
      reviewedBy: _optionalString(json, 'reviewedBy'),
      reviewedOn: _optionalString(json, 'reviewedOn'),
      scenes: scenes,
      reward: ChapterReward.fromJson(_map(json, 'reward') ?? const {}),
    );
  }

  final String id;
  final String realmId;
  final int order;
  final LocalizedText title;
  final bool isFree;
  final Set<AgeMode> ageModes;

  /// The subject expert who checked this chapter, and when (`YYYY-MM-DD`).
  final String? reviewedBy;
  final String? reviewedOn;

  final List<Scene> scenes;
  final ChapterReward reward;

  /// Only reviewed chapters ship in release builds.
  bool get isReviewed => reviewedBy != null && reviewedOn != null;
}

/// A collectible card found at the end of a chapter.
final class CollectibleCard {
  const CollectibleCard({
    required this.id,
    required this.realmId,
    required this.order,
    required this.name,
    required this.art,
  });

  factory CollectibleCard.fromJson(Json json) => CollectibleCard(
    id: _string(json, 'id'),
    realmId: _string(json, 'realmId'),
    order: _int(json, 'order'),
    name: _text(json, 'name'),
    art: _string(json, 'art'),
  );

  final String id;
  final String realmId;
  final int order;
  final LocalizedText name;
  final String art;
}

/// Everything the app can show, sorted by `order`.
final class ContentLibrary {
  ContentLibrary({required List<Realm> realms, required List<Chapter> chapters, required List<CollectibleCard> cards})
    : realms = List.unmodifiable(<Realm>[...realms]..sort((a, b) => a.order.compareTo(b.order))),
      chapters = List.unmodifiable(<Chapter>[...chapters]..sort((a, b) => a.order.compareTo(b.order))),
      cards = List.unmodifiable(<CollectibleCard>[...cards]..sort((a, b) => a.order.compareTo(b.order)));

  final List<Realm> realms;
  final List<Chapter> chapters;
  final List<CollectibleCard> cards;

  Realm? realm(String id) => realms.where((realm) => realm.id == id).firstOrNull;

  Chapter? chapter(String id) => chapters.where((chapter) => chapter.id == id).firstOrNull;

  CollectibleCard? card(String id) => cards.where((card) => card.id == id).firstOrNull;

  List<Chapter> chaptersOf(String realmId) => chapters.where((chapter) => chapter.realmId == realmId).toList();

  List<CollectibleCard> cardsOf(String realmId) => cards.where((card) => card.realmId == realmId).toList();
}
