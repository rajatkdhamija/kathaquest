import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/katha_button.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../content/domain/content_models.dart';
import '../../reward/presentation/reward_screen.dart';
import '../domain/chapter_run.dart';

/// What happens when a child finishes a chapter: save progress and show the
/// reward. Tests can replace it.
typedef ChapterFinished = Future<void> Function(BuildContext context, WidgetRef ref, ChapterRun run);

final chapterFinishedProvider = Provider<ChapterFinished>((ref) => finishChapter);

/// Plays a chapter scene by scene: picture, Listen, narration text, and the
/// scene's question with feedback.
class ChapterPlayerScreen extends ConsumerWidget {
  const ChapterPlayerScreen({required this.chapterId, super.key});

  final String chapterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider);
    return Scaffold(
      body: SafeArea(
        child: AsyncBody(
          values: [content],
          onRetry: () => ref.invalidate(contentProvider),
          builder: () {
            final chapter = content.requireValue.chapter(chapterId);
            if (chapter == null) return _Missing(onBack: () => goBack(context));
            return ChapterPlayer(chapter: chapter);
          },
        ),
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ScreenHeader(title: '', onBack: onBack),
        Expanded(
          child: Center(child: Text('This story is not here yet.', style: AppText.body(17))),
        ),
      ],
    );
  }
}

class ChapterPlayer extends ConsumerStatefulWidget {
  const ChapterPlayer({required this.chapter, super.key});

  final Chapter chapter;

  @override
  ConsumerState<ChapterPlayer> createState() => _ChapterPlayerState();
}

class _ChapterPlayerState extends ConsumerState<ChapterPlayer> {
  late ChapterRun _run = ChapterRun(widget.chapter);

  @override
  void initState() {
    super.initState();
    _audio; // Read now, while ref is usable.
  }

  final ScrollController _scroll = ScrollController();
  bool _finishing = false;
  bool _noAudio = false;

  // Kept for dispose, where ref can no longer be used.
  late final AudioService _audio = ref.read(audioServiceProvider);

  @override
  void dispose() {
    _scroll.dispose();
    unawaited(_audio.stop());
    super.dispose();
  }

  Future<void> _listen(StoryPrefs prefs) async {
    final played = await _audio.play(_run.scene.audioFor(prefs.ageMode).of(prefs.language));
    if (mounted) setState(() => _noAudio = !played);
  }

  void _pick(int index) {
    setState(() => _run = _run.pick(index));
    // Bring the feedback into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        unawaited(
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<void> _continue() async {
    if (_run.isComplete) {
      setState(() => _finishing = true);
      await _audio.stop();
      if (!mounted) return;
      await ref.read(chapterFinishedProvider)(context, ref, _run);
      if (mounted) setState(() => _finishing = false);
      return;
    }
    unawaited(_audio.stop());
    setState(() {
      _run = _run.next();
      _noAudio = false;
    });
    unawaited(ref.read(progressProvider.notifier).saveScene(widget.chapter, _run.sceneIndex).catchError((Object _) {}));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(storyPrefsProvider);
    final language = prefs.language;
    final chapter = widget.chapter;
    final scene = _run.scene;
    final choice = scene.choice;
    final lastPick = _run.lastPick;
    final realm = ref.watch(contentProvider).value?.realm(chapter.realmId);
    return Column(
      children: [
        ScreenHeader(
          title: chapter.title.of(language),
          language: language,
          onBack: () => goBack(context),
          trailing: Text(
            '${_run.sceneIndex + 1}/${chapter.scenes.length}',
            style: AppText.body(14, color: AppColors.muted, weight: FontWeight.w800),
            semanticsLabel: 'Scene ${_run.sceneIndex + 1} of ${chapter.scenes.length}',
          ),
        ),
        Expanded(
          child: ListView(
            key: const Key('chapterScroll'),
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 2, AppSizes.pagePadding, 24),
            children: [
              SceneArt(scene: scene, realmColor: realm?.color),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ListenButton(onPressed: () => _listen(prefs)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _noAudio ? 'Narration is coming soon.' : realm?.title.of(language) ?? '',
                      style: AppText.body(14, color: AppColors.muted, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(scene.textFor(prefs.ageMode).of(language), style: AppText.story(language, 18)),
              if (choice != null) ...[
                const SizedBox(height: 14),
                Text(choice.question.of(language), style: AppText.heading(language, 19)),
                for (final (index, option) in choice.options.indexed)
                  ChoiceButton(
                    label: option.text.of(language),
                    language: language,
                    state: !_run.picks.contains(index)
                        ? (_run.canContinue ? ChoiceState.idle : ChoiceState.open)
                        : option.correct
                        ? ChoiceState.right
                        : ChoiceState.wrong,
                    onTap: () => _pick(index),
                  ),
                if (lastPick != null)
                  FeedbackPanel(
                    text: choice.options[lastPick].feedback.of(language),
                    right: choice.options[lastPick].correct,
                    language: language,
                  ),
              ],
              const SizedBox(height: 18),
              KathaButton(
                label: _run.isLastScene ? 'Finish' : 'Next',
                icon: _run.isLastScene ? Icons.star_rounded : Icons.arrow_forward_rounded,
                busy: _finishing,
                onPressed: _run.canContinue ? _continue : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The scene picture: the bundled still for now, Rive later.
class SceneArt extends StatelessWidget {
  const SceneArt({required this.scene, this.realmColor, super.key});

  final Scene scene;
  final String? realmColor;

  @override
  Widget build(BuildContext context) {
    final image = scene.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      child: AspectRatio(
        aspectRatio: 320 / 190,
        child: isBundledSvg(image)
            ? SvgPicture.asset(image!, fit: BoxFit.cover, excludeFromSemantics: true)
            : ColoredBox(
                color: colorFromHex(realmColor ?? '', fallback: AppColors.card),
                child: const Icon(Icons.auto_stories_rounded, size: 72, color: AppColors.secondary),
              ),
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  const _ListenButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.secondary,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: AppText.display(17),
      ),
      icon: const Icon(Icons.volume_up_rounded),
      label: const Text('Listen'),
    );
  }
}

enum ChoiceState {
  /// Can be picked.
  open,

  /// Not picked, and the answer is already found.
  idle,
  right,
  wrong,
}

/// One answer button, coloured once picked.
class ChoiceButton extends StatelessWidget {
  const ChoiceButton({
    required this.label,
    required this.language,
    required this.state,
    required this.onTap,
    super.key,
  });

  final String label;
  final StoryLanguage language;
  final ChoiceState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, border) = switch (state) {
      ChoiceState.right => (AppColors.rightSoft, AppColors.secondary),
      ChoiceState.wrong => (AppColors.wrongSoft, AppColors.primary),
      _ => (AppColors.card, AppColors.border),
    };
    final enabled = state == ChoiceState.open;
    final radius = BorderRadius.circular(AppSizes.buttonRadius);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: switch (state) {
          ChoiceState.right => '$label, right answer',
          ChoiceState.wrong => '$label, tried',
          _ => label,
        },
        excludeSemantics: true,
        onTap: enabled ? onTap : null,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: border, width: 2),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppText.story(
                          language,
                          16,
                          color: state == ChoiceState.idle ? AppColors.muted : AppColors.text,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (state == ChoiceState.right)
                      const Icon(Icons.check_circle_rounded, color: AppColors.secondary)
                    else if (state == ChoiceState.wrong)
                      const Icon(Icons.refresh_rounded, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The explanation after a pick: teal for the story's answer, vermilion
/// (kind, never scolding) for a pick to rethink.
class FeedbackPanel extends StatelessWidget {
  const FeedbackPanel({required this.text, required this.right, required this.language, super.key});

  final String text;
  final bool right;
  final StoryLanguage language;

  @override
  Widget build(BuildContext context) {
    final color = right ? AppColors.rightText : AppColors.wrongText;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: right ? AppColors.rightSoft : AppColors.wrongSoft,
          borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(right ? Icons.auto_awesome_rounded : Icons.lightbulb_rounded, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: AppText.story(language, 16, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
