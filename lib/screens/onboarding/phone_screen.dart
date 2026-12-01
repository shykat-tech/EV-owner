import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/onboarding_provider.dart';
import '../../theme/app_spacing.dart';
import 'onboarding_step.dart';

/// Onboarding step 2: the Bangladeshi mobile number.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  // If the owner comes back to this step, show what they typed before.
  late final _controller = TextEditingController(
    text: ref.read(onboardingProvider).phone.replaceFirst('+880', ''),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(onboardingProvider.notifier).setPhone('+880${_controller.text}');
    context.go('/onboarding/otp');
  }

  @override
  Widget build(BuildContext context) {
    final firstName = ref.watch(
      onboardingProvider.select((d) => d.name.split(' ').first),
    );

    return OnboardingStep(
      step: 2,
      title: firstName.isEmpty
          ? 'Your mobile number?'
          : 'Nice to meet you, $firstName.',
      subtitle: "We'll text you a code to confirm your number.",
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
            ),
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            // Only digits, at most 10 (e.g. 1712345678).
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            onFieldSubmitted: (_) => _submit(),
            validator: (value) {
              final digits = value ?? '';
              if (digits.length != 10 || !digits.startsWith('1')) {
                return 'Enter a 10-digit number, e.g. 1712345678';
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
      ],
    );
  }
}
