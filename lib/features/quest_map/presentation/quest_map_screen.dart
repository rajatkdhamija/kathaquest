import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/placeholder_page.dart';
import '../../content/domain/content_models.dart';

/// Home: realms with progress. Built in step 4; for now it shows the account
/// and content state in debug builds so setup can be checked on a device.
class QuestMapScreen extends ConsumerWidget {
  const QuestMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    final content = ref.watch(contentProvider);
    final accountStatus = switch (account) {
      AsyncData(:final value) when value.isCloud => 'Signed in to Firebase',
      AsyncData() => 'Saving on this device (Firebase not connected)',
      AsyncError() => 'Sign-in failed',
      _ => 'Signing in…',
    };
    final contentStatus = switch (content) {
      AsyncData(:final value) =>
        'Content: ${value.realms.length} realms, ${value.chapters.length} chapters, ${value.cards.length} cards',
      AsyncError(:final error) => 'Content failed to load: $error',
      _ => 'Loading content…',
    };
    return PlaceholderPage(
      title: 'Choose your quest',
      message: 'Ramayana, Mahabharata and the Sakhis of Guru Nanak Dev Ji will appear here.',
      footer: kDebugMode
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(accountStatus, style: AppText.muted),
                Text(contentStatus, style: AppText.muted),
                for (final chapter in content.value?.chapters ?? const <Chapter>[])
                  TextButton(
                    onPressed: () => context.push(Routes.chapter(chapter.id)),
                    child: Text('Play: ${chapter.title.en}'),
                  ),
              ],
            )
          : null,
    );
  }
}
