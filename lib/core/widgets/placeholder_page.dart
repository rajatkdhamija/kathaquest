import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// A tab whose real screen comes in a later build step.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({required this.title, required this.message, this.footer, super.key});

  final String title;
  final String message;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      children: [
        Text(title, style: AppText.title),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppSizes.cardRadius)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(message, style: AppText.body(16)),
          ),
        ),
        if (footer != null) ...[const SizedBox(height: 12), footer!],
      ],
    );
  }
}
