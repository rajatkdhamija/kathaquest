import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/katha_widgets.dart';

/// The card collection: found cards and silhouettes of the rest, filtered by realm.
class CardsScreen extends ConsumerStatefulWidget {
  const CardsScreen({super.key});

  @override
  ConsumerState<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends ConsumerState<CardsScreen> {
  /// Null shows every realm.
  String? _realmId;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final progress = ref.watch(progressProvider);
    final language = ref.watch(storyPrefsProvider).language;
    return AsyncBody(
      values: [content, progress],
      onRetry: () => ref.invalidate(contentProvider),
      builder: () {
        final library = content.requireValue;
        final realmIds = ref.watch(visibleRealmsProvider).map((realm) => realm.id).toSet();
        final cards = library.cards.where((card) => realmIds.contains(card.realmId)).toList();
        final realms = [
          for (final realm in ref.watch(visibleRealmsProvider))
            if (cards.any((card) => card.realmId == realm.id)) realm,
        ];
        final shown = cards.where((card) => _realmId == null || card.realmId == _realmId).toList();
        final found = cards.where((card) => progress.requireValue.hasCard(card.id)).length;
        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            Text('My cards', style: AppText.title),
            Text('$found of ${cards.length} found', style: AppText.muted),
            const SizedBox(height: 12),
            ChoiceChips<String?>(
              values: [null, ...realms.map((realm) => realm.id)],
              selected: _realmId,
              label: (id) => id == null ? 'All' : library.realm(id)!.title.of(language),
              onSelected: (id) => setState(() => _realmId = id),
            ),
            const SizedBox(height: 12),
            if (shown.isEmpty)
              Text('Finish a chapter to find your first card.', style: AppText.body(16, color: AppColors.muted))
            else
              GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 3 / 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final card in shown)
                    CollectibleCardTile(
                      name: card.name.of(language),
                      art: card.art,
                      found: progress.requireValue.hasCard(card.id),
                      language: language,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
