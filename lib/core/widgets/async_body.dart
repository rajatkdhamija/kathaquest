import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'katha_button.dart';

/// Shows a spinner while any value loads, a friendly retry on error, and
/// [builder] once everything has data.
class AsyncBody extends StatelessWidget {
  const AsyncBody({required this.values, required this.builder, required this.onRetry, super.key});

  final List<AsyncValue<Object?>> values;
  final Widget Function() builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (values.any((value) => value.hasError && !value.hasValue)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.muted),
              const SizedBox(height: 12),
              Text("Something didn't load.", style: AppText.display(20)),
              const SizedBox(height: 16),
              KathaButton(label: 'Try again', onPressed: onRetry),
            ],
          ),
        ),
      );
    }
    if (values.any((value) => !value.hasValue)) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    return builder();
  }
}
