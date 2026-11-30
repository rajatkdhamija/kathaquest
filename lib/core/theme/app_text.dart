import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Narration languages. Story text comes in each of these.
enum StoryLanguage {
  en('English'),
  hi('हिन्दी'),
  pa('ਪੰਜਾਬੀ');

  const StoryLanguage(this.label);

  /// The language's name in its own script.
  final String label;
}

/// Text styles: Baloo 2 for headings and buttons, Nunito for English body
/// copy, Noto Sans Devanagari for Hindi and Baloo Paaji 2 for Punjabi.
/// Fonts are bundled in `assets/google_fonts/`.
abstract final class AppText {
  static TextStyle display(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w800}) =>
      GoogleFonts.baloo2(fontSize: size, fontWeight: weight, color: color, height: 1.1);

  static TextStyle body(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.nunito(fontSize: size, fontWeight: weight, color: color, height: 1.45);

  static TextStyle devanagari(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.notoSansDevanagari(fontSize: size, fontWeight: weight, color: color, height: 1.5);

  static TextStyle gurmukhi(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.balooPaaji2(fontSize: size, fontWeight: weight, color: color, height: 1.35);

  /// Story text in [language]: narration, choices and feedback.
  static TextStyle story(StoryLanguage language, double size, {Color color = AppColors.text}) => switch (language) {
    StoryLanguage.en => body(size, color: color),
    StoryLanguage.hi => devanagari(size, color: color),
    StoryLanguage.pa => gurmukhi(size, color: color, weight: FontWeight.w600),
  };

  /// A heading in [language]: Baloo 2 for English, and fonts that have the
  /// letters for Hindi and Punjabi (Baloo 2 has neither).
  static TextStyle heading(StoryLanguage language, double size, {Color color = AppColors.text}) => switch (language) {
    StoryLanguage.en => display(size, color: color),
    StoryLanguage.hi => devanagari(size * 0.92, color: color, weight: FontWeight.w700).copyWith(height: 1.3),
    StoryLanguage.pa => gurmukhi(size, color: color, weight: FontWeight.w800).copyWith(height: 1.2),
  };

  static TextStyle get title => display(26);

  static TextStyle get sectionLabel => body(14, color: AppColors.muted, weight: FontWeight.w800);

  static TextStyle get muted => body(14, color: AppColors.muted);
}
