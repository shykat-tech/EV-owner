import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/onboarding_provider.dart';
import '../../theme/app_spacing.dart';

/// Onboarding step 3: the SMS code. In the prototype, any 6 digits work.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _codeLength = 6;

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _verify() {
    if (!_formKey.currentState!.validate()) return;
    // Prototype: no real check. Phase 8 verifies the code on the server.
    context.go('/onboarding/car');
  }

  void _resend() {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('New code sent (demo)')));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final phone = ref.watch(onboardingProvider.select((draft) => draft.phone));

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enter the code', style: textTheme.displaySmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sent to $phone. In this prototype, any 6 digits work.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextFormField(
                  controller: _codeController,
                  autofocus: true, // keyboard opens straight away
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontFamily: textTheme.bodyLarge?.fontFamily,
                    letterSpacing: AppSpacing.md,
                  ),
                  decoration: const InputDecoration(hintText: '••••••'),
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(_codeLength),
                  ],
                  // Continue automatically once all 6 digits are typed.
                  onChanged: (value) {
                    if (value.length == _codeLength) _verify();
                  },
                  validator: (value) => (value ?? '').length == _codeLength
                      ? null
                      : 'Enter the $_codeLength-digit code',
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _resend,
                  child: const Text('Resend code'),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _verify,
                    child: const Text('Verify'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
