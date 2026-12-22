import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../progress/progress_store.dart';
import '../theme/app_theme.dart';

/// The teacher-code field: tries the code against each locked level, lowest
/// first, and reports the level it unlocked through [onUnlocked].
class UnlockCodeForm extends StatelessWidget {
  const UnlockCodeForm({super.key, this.onUnlocked});

  final ValueChanged<int>? onUnlocked;

  bool _unlock(BuildContext context, String code) {
    final messenger = ScaffoldMessenger.of(context);
    final progress = context.read<ProgressStore>();
    for (final level in [2, 3]) {
      if (!progress.isUnlocked(level) && progress.tryUnlock(level, code)) {
        messenger.showSnackBar(
          SnackBar(content: Text('Level $level unlocked!')),
        );
        onUnlocked?.call(level);
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => CodeForm(
    prompt: 'Enter the code that has been given to unlock the next level',
    button: 'Unlock',
    onSubmit: (code) => _unlock(context, code),
  );
}

/// A card with one teacher-code field. [onSubmit] returns whether the code
/// was right; a wrong one shows the error.
class CodeForm extends StatefulWidget {
  const CodeForm({
    super.key,
    required this.prompt,
    required this.button,
    required this.onSubmit,
  });

  final String prompt;
  final String button;
  final bool Function(String code) onSubmit;

  @override
  State<CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends State<CodeForm> {
  final _controller = TextEditingController();
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final accepted = widget.onSubmit(_controller.text);
    if (!mounted) return;
    if (accepted) _controller.clear();
    setState(() => _failed = !accepted);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.prompt, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _failed = false),
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: '[ C O D E ]',
                errorText: _failed
                    ? "That code didn't work. Check with your teacher."
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lightTeal,
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.primary, width: 2),
              ),
              onPressed: _submit,
              child: Text(widget.button),
            ),
          ],
        ),
      ),
    );
  }
}
