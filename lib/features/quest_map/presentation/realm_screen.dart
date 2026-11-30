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
import '../domain/chapter_slots.dart';

/// One realm's chapters: done, up next, open, locked (needs a pack) and
/// coming soon.
class RealmScreen extends ConsumerWidget {
  const RealmScreen({required this.realmId, super.key});

  final String realmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    final progress = ref.watch(progressProvider);
    final access = ref.watch(accessProvider);
    final language = ref.watch(storyPrefsProvider).language;
    return Scaffold(
      body: SafeArea(
        child: AsyncBody(
          values: [content, progress],
          onRetry: () => ref.invalidate(contentProvider),
          builder: () {
            final library = content.requireValue;
            final realm = library.realm(realmId);
            if (realm == null) {
              return Column(
                children: [
                  ScreenHeader(title: '', onBack: () => goBack(context)),
                  Expanded(
                    child: Center(child: Text('This quest is not here yet.', style: AppText.body(17))),
                  ),
                ],
              );
            }
            final chapters = library.chaptersOf(realm.id);
            final slots = ChapterSlots.of(
              realm: realm,
              chapters: chapters,
              progress: progress.requireValue,
              access: access,
            );
            final count = ChapterSlots.count(realm, chapters, progress.requireValue);
            final cardsFound = library.cardsOf(realm.id).where((card) => progress.requireValue.hasCard(card.id)).length;
            return Column(
              children: [
                ScreenHeader(title: realm.title.of(language), language: language, onBack: () => goBack(context)),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 24),
                    children: [
                      SoftCard(
                        color: colorFromHex(realm.color),
                        child: Row(
                          children: [
                            RealmIcon(icon: realm.icon, color: realm.color, size: 56),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!realm.subtitle.isEmpty)
                                    Text(realm.subtitle.of(language), style: AppText.heading(language, 20)),
                                  Text(
                                    '${count.done} of ${count.total} done · $cardsFound '
                                    '${cardsFound == 1 ? 'card' : 'cards'} found',
                                    style: AppText.muted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final slot in slots)
                        _SlotRow(
                          slot: slot,
                          language: language,
                          onPlay: slot.chapter == null ? null : () => context.push(Routes.chapter(slot.chapter!.id)),
                          onUnlock: () => context.push(Routes.paywall(realmId: realm.id)),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.slot, required this.language, required this.onPlay, required this.onUnlock});

  final ChapterSlot slot;
  final StoryLanguage language;
  final VoidCallback? onPlay;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final chapter = slot.chapter;
    final (badgeColor, badgeText) = switch (slot.state) {
      SlotState.done => (AppColors.secondary, Colors.white),
      SlotState.upNext => (AppColors.primary, Colors.white),
      _ => (AppColors.card, AppColors.text),
    };
    final subtitle = switch (slot.state) {
      SlotState.done => 'Done · play again',
      SlotState.upNext => 'Up next · ${chapter!.scenes.length} scenes',
      SlotState.open => '${chapter!.scenes.length} scenes',
      SlotState.locked => 'Epic pack',
      SlotState.comingSoon => 'Coming soon',
    };
    final Widget action = switch (slot.state) {
      SlotState.upNext => _Pill(label: 'Start', filled: true, onTap: onPlay),
      SlotState.open => _Pill(label: 'Play', filled: false, onTap: onPlay),
      SlotState.locked => _Pill(label: 'Unlock', filled: false, onTap: onUnlock),
      SlotState.done => const Icon(Icons.check_rounded, color: AppColors.secondary),
      SlotState.comingSoon => const SizedBox.shrink(),
    };
    return InkWell(
      onTap: switch (slot.state) {
        SlotState.locked => onUnlock,
        SlotState.comingSoon => null,
        _ => onPlay,
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: slot.state == SlotState.locked || slot.state == SlotState.comingSoon
                  ? const Icon(Icons.lock_rounded, size: 18, color: AppColors.muted)
                  : Text('${slot.order}', style: AppText.display(16, color: badgeText)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chapter?.title.of(language) ?? 'Chapter ${slot.order}',
                    style: AppText.body(
                      16,
                      weight: FontWeight.w800,
                      color: chapter == null ? AppColors.muted : AppColors.text,
                    ),
                  ),
                  Text(subtitle, style: AppText.muted),
                ],
              ),
            ),
            action,
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.filled, required this.onTap});

  final String label;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: filled ? AppColors.primary : AppColors.card,
        foregroundColor: filled ? Colors.white : AppColors.text,
        minimumSize: const Size(64, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: AppText.display(16),
      ),
      child: Text(label),
    );
  }
}
