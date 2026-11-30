import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_page.dart';

/// Parent settings, behind the parent gate. Built in step 6.
class ParentSettingsScreen extends StatelessWidget {
  const ParentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: 'Parent settings',
    message: 'Traditions, age mode and narration language will be set here.',
  );
}
