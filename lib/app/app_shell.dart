import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// The three tabs: Quests, Cards, Parent.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  static const List<({String label, IconData icon})> _tabs = [
    (label: 'Quests', icon: Icons.map_rounded),
    (label: 'Cards', icon: Icons.style_rounded),
    (label: 'Parent', icon: Icons.shield_rounded),
  ];

  @override
  Widget build(BuildContext context) {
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
                      onTap: () => shell.goBranch(index, initialLocation: index == shell.currentIndex),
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
