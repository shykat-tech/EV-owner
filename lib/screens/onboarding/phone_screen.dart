import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/onboarding_provider.dart';
import '../../theme/app_spacing.dart';

/// Onboarding step 2: name + Bangladeshi mobile number.
///
/// A ConsumerStatefulWidget: stateful (it owns the text controllers and the
/// form) AND it can use `ref` to talk to providers.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  // Identifies the Form, so we can ask it to validate all its fields.
  final _formKey = GlobalKey<FormState>();

  // Controllers hold the text typed into each field (like a ref to an input).
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // If the owner comes back to this step, show what they typed before.
    final draft = ref.read(onboardingProvider);
    _nameController.text = draft.name;
    _phoneController.text = draft.phone.replaceFirst('+880', '');
  }

  @override
  void dispose() {
    // Controllers must be disposed, or they leak memory
    // (like removing an event listener in a useEffect cleanup).
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    // Runs every field's validator; true if all of them return null.
    if (!_formKey.currentState!.validate()) return;

    ref
        .read(onboardingProvider.notifier)
        .setContact(
          name: _nameController.text.trim(),
          phone: '+880${_phoneController.text}',
        );
    context.go('/onboarding/otp');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        // Scrollable, so the keyboard never hides the button.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Join the club', style: textTheme.displaySmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  "We'll text you a code to confirm your number.",
                  style: textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next, // "next" key
                  autofillHints: const [AutofillHints.name],
                  // Return an error message, or null if the value is fine.
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _phoneController,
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
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('Send code'),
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
