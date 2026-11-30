import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/placeholder_page.dart';

/// Home: realms with progress. Built in step 4; for now it shows the account
/// state in debug builds so setup can be checked on a device.
class QuestMapScreen extends ConsumerWidget {
  const QuestMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    return PlaceholderPage(
      title: 'Choose your quest',
      message: 'Ramayana, Mahabharata and the Sakhis of Guru Nanak Dev Ji will appear here.',
      footer: kDebugMode
          ? Text(switch (account) {
              AsyncData(:final value) when value.isCloud => 'Signed in to Firebase',
              AsyncData() => 'Saving on this device (Firebase not connected)',
              AsyncError() => 'Sign-in failed',
              _ => 'Signing in…',
            }, style: AppText.muted)
          : null,
    );
  }
}
