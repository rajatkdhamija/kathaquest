import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/katha_button.dart';

/// A multiplication question a young child is unlikely to answer.
final class GateQuestion {
  const GateQuestion(this.a, this.b);

  /// 3–8 times 4–8, as in the prototype: answers from 12 to 64.
  factory GateQuestion.random(Random random) => GateQuestion(3 + random.nextInt(6), 4 + random.nextInt(5));

  final int a;
  final int b;

  int get answer => a * b;

  bool accepts(String input) => int.tryParse(input.trim()) == answer;
}

/// Used by tests to make the question predictable.
final gateRandomProvider = Provider<Random>((ref) => Random());

/// Shows the parent gate. Returns true only when a grown-up answered it.
///
/// With [allowRecent], a gate passed in the last few minutes is enough (used
/// for the dashboard). Purchases and external links always ask again.
Future<bool> requireParent(BuildContext context, WidgetRef ref, {bool allowRecent = false}) async {
  final gate = ref.read(parentGateProvider.notifier);
  if (allowRecent && gate.isUnlocked) return true;
  final question = GateQuestion.random(ref.read(gateRandomProvider));
  final passed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    barrierColor: const Color(0x990A0814),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (context) => ParentGateSheet(question: question),
  );
  if (!(passed ?? false)) return false;
  // Only the parent area stays open for a while. A gate passed for a
  // purchase or a link counts for that one action.
  if (allowRecent) gate.unlock();
  return true;
}

class ParentGateSheet extends StatefulWidget {
  const ParentGateSheet({required this.question, super.key});

  final GateQuestion question;

  @override
  State<ParentGateSheet> createState() => _ParentGateSheetState();
}

class _ParentGateSheetState extends State<ParentGateSheet> {
  final TextEditingController _answer = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.question.accepts(_answer.text)) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _error = 'Not quite. Try again.');
    _answer.selection = TextSelection(baseOffset: 0, extentOffset: _answer.text.length);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 22, 20, 30 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.shield_rounded, color: AppColors.secondary, size: 26),
              const SizedBox(width: 8),
              Text('Grown-ups only', style: AppText.display(22)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Answer to continue. This keeps purchases, settings and links away from little fingers.',
            style: AppText.muted,
          ),
          const SizedBox(height: 14),
          Text('What is ${widget.question.a} × ${widget.question.b}?', style: AppText.display(30)),
          const SizedBox(height: 8),
          TextField(
            key: const Key('parentGateAnswer'),
            controller: _answer,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
            style: AppText.body(18, weight: FontWeight.w700),
            decoration: const InputDecoration(hintText: 'Answer'),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: AppText.body(15, color: AppColors.wrongText, weight: FontWeight.w700),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: KathaOutlineButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop(false)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KathaButton(label: 'Continue', onPressed: _submit),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
