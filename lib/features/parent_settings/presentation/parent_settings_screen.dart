import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../core/constants/links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/katha_button.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../content/domain/content_models.dart';
import '../../parent_gate/open_link.dart';
import '../../paywall/data/purchases_service.dart';
import '../../paywall/domain/access.dart';
import '../../paywall/presentation/paywall_screen.dart';

/// Parent settings, behind the parent gate: which child, which traditions,
/// age mode, narration language, progress and purchases.
class ParentSettingsScreen extends ConsumerWidget {
  const ParentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final children = ref.watch(childrenProvider);
    final progress = ref.watch(progressProvider);
    final child = ref.watch(activeChildProvider);
    final access = ref.watch(accessProvider);
    return AsyncBody(
      values: [content, children, progress],
      onRetry: () => ref.invalidate(contentProvider),
      builder: () {
        final library = content.requireValue;
        if (child == null) return const SizedBox.shrink();
        final controller = ref.read(childrenProvider.notifier);
        final chaptersDone = progress.requireValue.chapters.values.where((chapter) => chapter.isCompleted).length;
        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            Text('Parent settings', style: AppText.title),
            const SizedBox(height: 14),
            const _Label('Child'),
            ChoiceChips<String>(
              values: [for (final profile in children.requireValue) profile.id],
              selected: child.id,
              label: (id) => children.requireValue.firstWhere((profile) => profile.id == id).name,
              onSelected: (id) => ref.read(activeChildIdProvider.notifier).select(id),
            ),
            if (children.requireValue.length < ChildrenController.maxChildren)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.push(Routes.addChild),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add a child'),
                ),
              ),
            const SizedBox(height: 6),
            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                '${child.name}: level ${child.level}, ${child.stars} stars, $chaptersDone '
                '${chaptersDone == 1 ? 'chapter' : 'chapters'} finished, ${progress.requireValue.cards.length} '
                '${progress.requireValue.cards.length == 1 ? 'card' : 'cards'} found.',
                style: AppText.body(15),
              ),
            ),
            const _Label('Show these traditions'),
            SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  for (final realm in library.realms)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(realm.title.en, style: AppText.body(16, weight: FontWeight.w700)),
                      value: child.shows(realm.id),
                      onChanged: (show) => controller.save(
                        child.copyWith(
                          hiddenRealms: show
                              ? ({...child.hiddenRealms}..remove(realm.id))
                              : {...child.hiddenRealms, realm.id},
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const _Label('Age mode'),
            ChoiceChips<AgeMode>(
              values: AgeMode.values,
              selected: child.ageMode,
              label: (mode) => mode == AgeMode.gentle ? 'Gentle (5–7)' : 'Full story (8–11)',
              onSelected: (mode) => controller.save(child.copyWith(ageMode: mode)),
            ),
            const SizedBox(height: 6),
            Text('Gentle mode tells battles without showing them.', style: AppText.muted),
            const _Label('Narration'),
            ChoiceChips(
              values: StoryLanguage.values,
              selected: child.language,
              label: (language) => language.label,
              onSelected: (language) => controller.save(child.copyWith(language: language)),
            ),
            const SizedBox(height: 6),
            Text('Stories not yet translated are told in English.', style: AppText.muted),
            const _Label('Purchases'),
            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Text(_purchaseSummary(access, library), style: AppText.body(15)),
            ),
            const SizedBox(height: 12),
            if (!access.hasAllAccess) ...[
              KathaButton(label: 'See unlock options', onPressed: () => context.push(Routes.paywall())),
              const SizedBox(height: 10),
            ],
            KathaOutlineButton(label: 'Restore purchases', onPressed: () => restorePurchases(context, ref)),
            if (ref.watch(environmentProvider).usesFakeStore) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => unawaited((ref.read(purchasesServiceProvider) as FakePurchasesService).setActive({})),
                child: const Text('Debug: clear test purchases'),
              ),
            ],
            const _Label('About'),
            _LinkRow(label: 'Privacy policy', onTap: () => openLinkForParent(context, ref, Links.privacy)),
            _LinkRow(label: 'Terms of use', onTap: () => openLinkForParent(context, ref, Links.terms)),
            _LinkRow(label: 'Contact support', onTap: () => openLinkForParent(context, ref, Links.support)),
          ],
        );
      },
    );
  }

  static String _purchaseSummary(Access access, ContentLibrary library) {
    if (access.hasAllAccess) return 'All access: every quest, now and in the future.';
    final owned = [
      for (final realm in library.realms)
        if (access.ownsRealm(realm.id)) realm.title.en,
    ];
    if (owned.isEmpty) return 'Free: the first chapter of every quest.';
    return 'Epic packs: ${owned.join(', ')}.';
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(text, style: AppText.sectionLabel),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: AppText.body(16, weight: FontWeight.w700)),
      trailing: const Icon(Icons.open_in_new_rounded, color: AppColors.muted),
      onTap: onTap,
    );
  }
}
