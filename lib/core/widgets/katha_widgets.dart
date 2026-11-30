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
  const ScreenHeader({
    required this.title,
    required this.onBack,
    this.trailing,
    this.language = StoryLanguage.en,
    super.key,
  });

  final String title;

  /// The language of [title], for the right font.
  final StoryLanguage language;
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
            child: Text(title, style: AppText.heading(language, 20), maxLines: 1, overflow: TextOverflow.ellipsis),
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
    // Decorative: the text beside each bar already says the progress.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1),
          minHeight: height,
          color: color,
          backgroundColor: AppColors.border,
        ),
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

/// A wrap of chips where exactly one is selected, as in the prototype.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final value in values)
          ChoiceChip(
            label: Text(label(value)),
            selected: value == selected,
            onSelected: (_) => onSelected(value),
            showCheckmark: false,
            labelStyle: AppText.body(
              15,
              color: value == selected ? Colors.white : AppColors.text,
              weight: FontWeight.w700,
            ),
            selectedColor: AppColors.secondary,
            backgroundColor: AppColors.card,
            side: BorderSide(color: value == selected ? AppColors.secondary : AppColors.border, width: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
      ],
    );
  }
}

/// A collectible card: gold-to-vermilion frame when found, grey silhouette
/// with "???" when not.
class CollectibleCardTile extends StatelessWidget {
  const CollectibleCardTile({
    required this.name,
    required this.art,
    required this.found,
    this.language = StoryLanguage.en,
    super.key,
  });

  final String name;
  final StoryLanguage language;
  final String art;
  final bool found;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: found ? name : 'Card not found yet',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: found ? AppColors.cardFrame : null,
            color: found ? null : AppColors.locked,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: found ? Colors.white : AppColors.lockedInner,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: found && isBundledSvg(art)
                      ? SvgPicture.asset(art, excludeFromSemantics: true)
                      : Icon(found ? Icons.star_rounded : Icons.lock_rounded, color: AppColors.muted, size: 28),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  found ? name : '???',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.heading(
                    found ? language : StoryLanguage.en,
                    13,
                    color: found ? Colors.white : AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
