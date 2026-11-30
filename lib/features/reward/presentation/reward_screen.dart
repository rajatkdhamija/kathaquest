import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/katha_button.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../story_player/domain/chapter_run.dart';

/// Saves a finished chapter and opens the reward screen. If saving fails the
/// child stays on the last scene and can tap Finish again.
Future<void> finishChapter(BuildContext context, WidgetRef ref, ChapterRun run) async {
  try {
    final outcome = await ref.read(progressProvider.notifier).finish(run.chapter);
    if (outcome == null || !context.mounted) return;
    ref.read(lastOutcomeProvider.notifier).show(outcome);
    context.pushReplacement(Routes.reward);
  } on Object {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That did not save. Tap Finish again.')));
  }
}

/// Chapter reward: the card, the value badge and a question for the family.
class RewardScreen extends ConsumerWidget {
  const RewardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outcome = ref.watch(lastOutcomeProvider);
    final library = ref.watch(contentProvider).value;
    final progress = ref.watch(progressProvider).value;
    final language = ref.watch(storyPrefsProvider).language;
    if (outcome == null || library == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(Routes.quests);
      });
      return const Scaffold();
    }
    final chapter = outcome.chapter;
    final reward = chapter.reward;
    final card = library.card(reward.cardId);
    final found = library.cards.where((card) => progress?.hasCard(card.id) ?? false).length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            const SizedBox(height: 8),
            Center(
              child: SizedBox(
                width: 160,
                child: CollectibleCardTile(
                  name: card?.name.of(language) ?? '',
                  art: card?.art ?? '',
                  found: true,
                  language: language,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              outcome.newCard ? 'New card found!' : 'You finished it again!',
              style: AppText.display(26),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (outcome.starsEarned > 0) '+${outcome.starsEarned} stars',
                '$found of ${library.cards.length} cards',
              ].join(' · '),
              style: AppText.muted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.badge, borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: AppColors.accentDark, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Value badge: ${reward.value.name.of(language)}',
                          style: AppText.body(16, color: AppColors.badgeText, weight: FontWeight.w800),
                        ),
                        Text(
                          reward.value.meaning.of(language),
                          style: AppText.story(language, 15, color: AppColors.badgeText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SoftCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Talk about it tonight', style: AppText.body(16, weight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(reward.talkPrompt.of(language), style: AppText.story(language, 16, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            KathaButton(label: 'See my cards', onPressed: () => context.go(Routes.cards)),
            const SizedBox(height: 10),
            KathaOutlineButton(label: 'Back to the quest', onPressed: () => context.go(Routes.realm(chapter.realmId))),
          ],
        ),
      ),
    );
  }
}
