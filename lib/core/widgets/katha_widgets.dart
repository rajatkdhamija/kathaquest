import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Pops when there is somewhere to go back to, otherwise goes to [fallback].
void goBack(BuildContext context, {String fallback = '/quests'}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

/// A screen header: back button, title and an optional trailing widget.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({required this.title, required this.onBack, this.trailing, super.key});

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            iconSize: 28,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(title, style: AppText.display(20), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The soft teal-grey card from the prototype.
class SoftCard extends StatelessWidget {
  const SoftCard({required this.child, this.color = AppColors.card, this.onTap, this.padding, super.key});

  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.cardRadius);
    return Material(
      color: color,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(padding: padding ?? const EdgeInsets.all(12), child: child),
      ),
    );
  }
}

/// A thin rounded progress bar.
class ProgressBar extends StatelessWidget {
  const ProgressBar({required this.value, this.color = AppColors.secondary, this.height = 8, super.key});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        color: color,
        backgroundColor: AppColors.border,
      ),
    );
  }
}

/// Whether [path] is a bundled SVG the app can draw.
bool isBundledSvg(String? path) => path != null && path.startsWith('assets/') && path.endsWith('.svg');

/// Parses `#RRGGBB`, falling back to [fallback].
Color colorFromHex(String hex, {Color fallback = AppColors.card}) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return value == null || hex.length != 7 ? fallback : Color(0xFF000000 | value);
}

/// A realm's icon on its coloured tile.
class RealmIcon extends StatelessWidget {
  const RealmIcon({required this.icon, required this.color, this.size = 64, super.key});

  final String icon;
  final String color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = 'assets/icons/$icon.svg';
    const known = {'bow', 'wheel', 'fields'};
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: colorFromHex(color), borderRadius: BorderRadius.circular(size * 0.28)),
      alignment: Alignment.center,
      child: known.contains(icon)
          ? SvgPicture.asset(asset, width: size * 0.62, height: size * 0.62, excludeFromSemantics: true)
          : Icon(Icons.lock_rounded, color: AppColors.muted, size: size * 0.4),
    );
  }
}
