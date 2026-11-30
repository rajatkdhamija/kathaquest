import '../../../core/theme/app_text.dart';
import '../../content/domain/content_models.dart';

/// A child on this account. COPPA / GDPR-K: only a first name, an age mode
/// and learning stats; no photo, no contact details.
final class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.ageMode,
    required this.language,
    this.stars = 0,
    this.hiddenRealms = const {},
  });

  factory ChildProfile.fromJson(String id, Map<String, dynamic> json) => ChildProfile(
    id: id,
    name: json['name'] as String? ?? '',
    ageMode: AgeMode.parse(json['ageMode']) ?? AgeMode.gentle,
    language:
        StoryLanguage.values.where((language) => language.name == json['language']).firstOrNull ?? StoryLanguage.en,
    stars: (json['stars'] as num?)?.toInt() ?? 0,
    hiddenRealms: {...?(json['hiddenRealms'] as List<dynamic>?)?.whereType<String>()},
  );

  static const int maxNameLength = 20;
  static const int starsPerLevel = 100;

  final String id;
  final String name;
  final AgeMode ageMode;
  final StoryLanguage language;
  final int stars;

  /// Realms (traditions) a parent has turned off for this child.
  final Set<String> hiddenRealms;

  int get level => 1 + stars ~/ starsPerLevel;

  /// Progress through the current level, 0 to 1.
  double get levelProgress => (stars % starsPerLevel) / starsPerLevel;

  bool shows(String realmId) => !hiddenRealms.contains(realmId);

  Map<String, dynamic> toJson() => {
    'name': name,
    'ageMode': ageMode.name,
    'language': language.name,
    'stars': stars,
    'level': level,
    'hiddenRealms': hiddenRealms.toList()..sort(),
  };

  ChildProfile copyWith({
    String? name,
    AgeMode? ageMode,
    StoryLanguage? language,
    int? stars,
    Set<String>? hiddenRealms,
  }) => ChildProfile(
    id: id,
    name: name ?? this.name,
    ageMode: ageMode ?? this.ageMode,
    language: language ?? this.language,
    stars: stars ?? this.stars,
    hiddenRealms: hiddenRealms ?? this.hiddenRealms,
  );
}
