import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../features/parent_gate/parent_gate.dart';
import 'app_state.dart';

/// The three tabs: Quests, Cards, Parent. Parent is behind the parent gate.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  static const int parentTab = 2;

  final StatefulNavigationShell shell;

  static const List<({String label, IconData icon})> _tabs = [
    (label: 'Quests', icon: Icons.map_rounded),
    (label: 'Cards', icon: Icons.style_rounded),
    (label: 'Parent', icon: Icons.shield_rounded),
  ];

  Future<void> _select(BuildContext context, WidgetRef ref, int index) async {
    if (index == parentTab && index != shell.currentIndex) {
      if (!await requireParent(context, ref, allowRecent: true)) return;
    } else if (shell.currentIndex == parentTab && index != parentTab) {
      ref.read(parentGateProvider.notifier).lock();
    }
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(bottom: false, child: shell),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                for (final (index, tab) in _tabs.indexed)
                  Expanded(
                    child: _TabButton(
                      label: tab.label,
                      icon: tab.icon,
                      selected: index == shell.currentIndex,
                      onTap: () => _select(context, ref, index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label tab',
      excludeSemantics: true,
      container: true,
      // Keep the tap for screen readers: excludeSemantics drops the InkWell's.
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppText.body(13, color: color, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
