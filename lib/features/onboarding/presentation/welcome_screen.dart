import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/katha_button.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../content/domain/content_models.dart';
import '../../profile/domain/child_profile.dart';

/// First launch (and "Add a child"): first name, age mode, narration language.
/// Only a first name is asked for; no photo, no contact details.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({this.addingChild = false, super.key});

  final bool addingChild;

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final TextEditingController _name = TextEditingController();
  AgeMode _ageMode = AgeMode.gentle;
  StoryLanguage _language = StoryLanguage.en;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _saving = true);
    try {
      await ref.read(childrenProvider.notifier).add(name: _name.text, ageMode: _ageMode, language: _language);
      if (mounted) context.go(Routes.quests);
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That did not save. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            if (widget.addingChild)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => goBack(context, fallback: Routes.parent),
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              )
            else
              const SizedBox(height: 24),
            Text(
              widget.addingChild ? 'Add a child' : 'Katha Quest',
              style: AppText.display(34, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            Text(
              'Story quests from the Ramayana, the Mahabharata and the Sakhis of Guru Nanak Dev Ji.',
              style: AppText.body(16, color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            Text("Child's first name", style: AppText.sectionLabel),
            const SizedBox(height: 6),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [LengthLimitingTextInputFormatter(ChildProfile.maxNameLength)],
              style: AppText.body(18, weight: FontWeight.w700),
              decoration: const InputDecoration(hintText: 'First name'),
            ),
            const SizedBox(height: 20),
            Text('Age', style: AppText.sectionLabel),
            const SizedBox(height: 6),
            ChoiceChips<AgeMode>(
              values: AgeMode.values,
              selected: _ageMode,
              label: (mode) => mode == AgeMode.gentle ? '5–7 · Gentle' : '8–11 · Full story',
              onSelected: (mode) => setState(() => _ageMode = mode),
            ),
            const SizedBox(height: 6),
            Text('Gentle mode tells battles without showing them.', style: AppText.muted),
            const SizedBox(height: 20),
            Text('Narration', style: AppText.sectionLabel),
            const SizedBox(height: 6),
            ChoiceChips<StoryLanguage>(
              values: StoryLanguage.values,
              selected: _language,
              label: (language) => language.label,
              onSelected: (language) => setState(() => _language = language),
            ),
            const SizedBox(height: 28),
            KathaButton(
              label: widget.addingChild ? 'Add' : 'Start my quest',
              busy: _saving,
              onPressed: _name.text.trim().isEmpty ? null : _start,
            ),
          ],
        ),
      ),
    );
  }
}
