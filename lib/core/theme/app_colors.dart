import 'package:material_ui/material_ui.dart';

/// Design tokens from the Katha Quest prototype (`prototype/index.html`).
abstract final class AppColors {
  static const Color background = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFF1F6F5);
  static const Color primary = Color(0xFFE2442F);
  static const Color secondary = Color(0xFF0F6B6B);
  static const Color accent = Color(0xFFF2B134);
  static const Color accentDark = Color(0xFFB07A00);
  static const Color text = Color(0xFF1C1A17);
  static const Color muted = Color(0xFF5D6461);
  static const Color border = Color(0xFFDFE8E6);

  /// Feedback panels after a story choice.
  static const Color rightSoft = Color(0xFFE3F3F1);
  static const Color rightText = Color(0xFF0B4F4F);
  static const Color wrongSoft = Color(0xFFFDECE9);
  static const Color wrongText = Color(0xFF9D2414);

  /// Value badge on the chapter reward.
  static const Color badge = Color(0xFFFFF6DF);
  static const Color badgeText = Color(0xFF5A3D00);

  /// Locked cards and realms.
  static const Color locked = Color(0xFFD9DFDD);
  static const Color lockedInner = Color(0xFFEEF2F1);

  /// Collectible card frame: gold to vermilion.
  static const LinearGradient cardFrame = LinearGradient(
    begin: Alignment(-0.35, -1),
    end: Alignment(0.35, 1),
    colors: [accent, primary],
  );
}

/// Spacing and shape tokens shared by every screen.
abstract final class AppSizes {
  static const double buttonHeight = 54;
  static const double buttonRadius = 18;
  static const double cardRadius = 22;
  static const double minTap = 44;
  static const double pagePadding = 18;
}
