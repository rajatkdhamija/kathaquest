import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_text.dart';
import '../features/content/domain/content_models.dart';

/// How stories are told to the child on this device: age mode and narration
/// language. Comes from the child profile once profiles exist.
final class StoryPrefs {
  const StoryPrefs({this.ageMode = AgeMode.gentle, this.language = StoryLanguage.en});

  final AgeMode ageMode;
  final StoryLanguage language;
}

final storyPrefsProvider = Provider<StoryPrefs>((ref) => const StoryPrefs());
