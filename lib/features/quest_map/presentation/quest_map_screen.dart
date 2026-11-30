import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../content/domain/content_models.dart';
import '../../profile/domain/child_profile.dart';
import '../domain/chapter_slots.dart';

/// Home: the child's level and stars, then a card per realm with progress.
/// Coming-soon realms lead to the paywall (all access includes them).
class QuestMapScreen extends ConsumerWidget {
  const QuestMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final progress = ref.watch(progressProvider);
    final child = ref.watch(activeChildProvider);
    final language = ref.watch(storyPrefsProvider).language;
    return AsyncBody(
      values: [content, progress],
      onRetry: () => ref.invalidate(contentProvider),
      builder: () {
        final library = content.requireValue;
        final realms = ref.watch(visibleRealmsProvider);
        final open = realms.where((realm) => !realm.isComingSoon).toList();
        final soon = realms.where((realm) => realm.isComingSoon).toList();
        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            if (child != null) _LevelHeader(child: child),
            const SizedBox(height: 18),
            Text('Choose your quest', style: AppText.title),
            for (final realm in open)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _RealmCard(
                  realm: realm,
                  language: language,
                  count: ChapterSlots.count(realm, library.chaptersOf(realm.id), progress.requireValue),
                  onTap: () => context.push(Routes.realm(realm.id)),
                ),
              ),
            if (open.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('A grown-up can choose stories in Parent settings.', style: AppText.muted),
              ),
            if (soon.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text('Coming soon', style: AppText.sectionLabel),
              for (final realm in soon)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Opacity(
                    opacity: 0.75,
                    child: SoftCard(
                      onTap: () => context.push(Routes.paywall()),
                      child: Row(
                        children: [
                          const RealmIcon(icon: 'lock', color: '#E6EBEA'),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(realm.title.of(language), style: AppText.heading(language, 18)),
                                Text('Included in All access', style: AppText.muted),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _LevelHeader extends StatelessWidget {
  const _LevelHeader({required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final initial = child.name.isEmpty ? '?' : child.name.characters.first.toUpperCase();
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary,
          child: Text(initial, style: AppText.display(22, color: Colors.white)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${child.name} · Seeker level ${child.level}',
                style: AppText.body(16, weight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              ProgressBar(value: child.levelProgress, color: AppColors.accent),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          label: '${child.stars} stars',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppColors.badge, borderRadius: BorderRadius.circular(999)),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: AppColors.accentDark, size: 20),
                const SizedBox(width: 4),
                Text('${child.stars}', style: AppText.display(17, color: AppColors.accentDark)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RealmCard extends StatelessWidget {
  const _RealmCard({required this.realm, required this.language, required this.count, required this.onTap});

  final Realm realm;
  final StoryLanguage language;
  final ({int done, int total}) count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      child: Row(
        children: [
          RealmIcon(icon: realm.icon, color: realm.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(realm.title.of(language), style: AppText.heading(language, 18)),
                Text(
                  '${count.done} of ${count.total} ${realm.id == 'sakhis' ? 'sakhis' : 'chapters'}',
                  style: AppText.muted,
                ),
                const SizedBox(height: 6),
                ProgressBar(value: count.total == 0 ? 0 : count.done / count.total),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
