import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/member_accounts.dart';
import '../../providers/sign_in_provider.dart';
import '../../theme/app_spacing.dart';
import 'onboarding_step.dart';

/// Sign-in step 1: the mobile number our team registered the owner with.
/// Only numbers with an account (created in the admin panel) get through.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  // If the owner comes back to this step, show the number they used.
  late final _controller = TextEditingController(
    text: ref.read(signInProvider)?.phone.replaceFirst('+880', '') ?? '',
  );

  /// Set when the number has the right format but no account.
  /// The validator shows it under the field.
  bool _notRegistered = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    _notRegistered = false;
    if (!_formKey.currentState!.validate()) return; // wrong format

    final found = ref
        .read(signInProvider.notifier)
        .findAccount('+880${_controller.text}');
    if (!found) {
      _notRegistered = true;
      _formKey.currentState!.validate(); // run again: shows the message
      return;
    }
    context.go('/onboarding/otp');
  }

  /// Demo only: fills in one of the fake accounts' numbers.
  void _useDemoNumber(String number) {
    _controller.text = number;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return OnboardingStep(
      step: 1,
      title: 'Your mobile number',
      subtitle: 'The number your EV Club membership was created with.',
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              prefixText: '+880 ',
              hintText: '1712 345678',
              errorMaxLines: 3, // the "not registered" message is long
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            // Only digits, at most 10 (e.g. 1712345678).
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            // Typing again hides the "not registered" message.
            onChanged: (_) => _notRegistered = false,
            onFieldSubmitted: (_) => _submit(),
            validator: (value) {
              final digits = value ?? '';
              if (digits.length != 10 || !digits.startsWith('1')) {
                return 'Enter a 10-digit number, e.g. 1712345678';
              }
              if (_notRegistered) {
                return "This number isn't registered with EV Club yet. "
                    'Your dealer or our team can add you.';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submit,
            child: const Text('Send code'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Prototype helper: the numbers that have a fake account.
        Text(
          'Demo accounts',
          style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final number in MemberAccounts.demoNumbers)
              ActionChip(
                label: Text(number),
                onPressed: () => _useDemoNumber(number),
              ),
          ],
        ),
      ],
    );
  }
}
