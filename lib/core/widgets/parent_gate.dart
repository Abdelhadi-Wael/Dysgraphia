import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../i18n/l10n.dart';
import '../theme/khatty_theme.dart';

/// A simple adult-verification math question shown before leaving Child Mode
/// into Parent Mode (Results & Settings), so young children do not accidentally
/// change settings or delete profiles.
class ParentGateChallenge {
  const ParentGateChallenge(this.a, this.b);

  final int a;
  final int b;

  int get answer => a * b;
  String get prompt => '$a × $b = ?';

  /// Generates a multiplication pair in 3..9 × 4..9 (easy for adults,
  /// non-trivial for early elementary children to tap by accident).
  static ParentGateChallenge random([math.Random? rng]) {
    final r = rng ?? math.Random();
    return ParentGateChallenge(3 + r.nextInt(7), 4 + r.nextInt(6));
  }
}

/// Shows the Khatty "Adults only" verification dialog.
/// Returns `true` if the user solved the challenge, `false` if cancelled.
Future<bool> showParentGate(
  BuildContext context, {
  ParentGateChallenge? challenge,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => _ParentGateDialog(
      initialChallenge: challenge ?? ParentGateChallenge.random(),
    ),
  );
  return result ?? false;
}

class _ParentGateDialog extends StatefulWidget {
  const _ParentGateDialog({required this.initialChallenge});

  final ParentGateChallenge initialChallenge;

  @override
  State<_ParentGateDialog> createState() => _ParentGateDialogState();
}

class _ParentGateDialogState extends State<_ParentGateDialog> {
  late ParentGateChallenge _challenge = widget.initialChallenge;
  final _input = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_input.text.trim());
    if (parsed == _challenge.answer) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _error = context.l10n.t(
        'Not quite — try again',
        'ليست صحيحة — حاول مجدداً',
      );
      _input.clear();
      _challenge = ParentGateChallenge.random();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Dialog(
      backgroundColor: KhattyColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KhattyRadii.childCard),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: KhattyColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      color: KhattyColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.t('Adults only', 'للكبار فقط'),
                          style: text.titleLarge?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l.t(
                            'Solve to open Parent Mode',
                            'أجب للانتقال إلى وضع ولي الأمر',
                          ),
                          style: text.bodySmall?.copyWith(
                            color: KhattyColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: KhattyColors.childPaper,
                  borderRadius: BorderRadius.circular(KhattyRadii.card),
                  border: Border.all(color: KhattyColors.surfaceBorder),
                ),
                alignment: Alignment.center,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    _challenge.prompt,
                    key: const Key('parent-gate-prompt'),
                    style: text.headlineMedium?.copyWith(
                      color: KhattyColors.childInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('parent-gate-input'),
                controller: _input,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l.t('Answer', 'الإجابة'),
                  errorText: _error,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const Key('parent-gate-cancel'),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(l.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('parent-gate-submit'),
                    onPressed: _submit,
                    child: Text(l.t('Continue', 'متابعة')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
