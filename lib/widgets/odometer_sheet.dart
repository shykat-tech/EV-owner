import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/owner_provider.dart';
import '../theme/app_spacing.dart';
import '../utils/number_format.dart';
import '../utils/haptics.dart';

/// Opens the odometer sheet from the bottom: "Update odometer" in Car
/// details, "Log today's drive" from the streak.
Future<void> showOdometerSheet(
  BuildContext context, {
  String title = 'Update odometer',
}) {
  return showModalBottomSheet<void>(
    context: context,
    // The root navigator: the sheet opens above the floating tab bar,
    // not under it (the tab's own navigator sits below the bar).
    useRootNavigator: true,
    isScrollControlled: true, // lets it grow above the keyboard
    builder: (context) => Consumer(
      // Consumer: reads a provider right here, without a new widget class.
      builder: (context, ref, _) => _OdometerSheet(
        title: title,
        lastReadingKm: ref.read(ownerProvider)?.car.odometer?.km ?? 0,
      ),
    ),
  );
}

/// The bottom sheet for a new odometer reading. Saving it also logs
/// today for the streak (see [OwnerNotifier.updateOdometer]).
class _OdometerSheet extends ConsumerStatefulWidget {
  const _OdometerSheet({required this.lastReadingKm, required this.title});

  final String title;

  /// The last saved reading: the new one can't be lower (odometers only
  /// go up).
  final double lastReadingKm;

  @override
  ConsumerState<_OdometerSheet> createState() => _OdometerSheetState();
}

class _OdometerSheetState extends ConsumerState<_OdometerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(ownerProvider.notifier)
        .updateOdometer(double.parse(_controller.text));
    if (!mounted) return;
    Haptics.lightImpact();
    Navigator.of(context).pop(); // close the sheet
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      // viewInsets.bottom = the keyboard's height: the sheet moves up with it.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min, // only as tall as the content
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'The km on your dashboard right now. Trips you record from '
              'here on are added on top.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Odometer',
                suffixText: 'km',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7), // up to 9,999,999 km
              ],
              onFieldSubmitted: (_) => _save(),
              validator: (value) {
                final km = double.tryParse(value ?? '');
                if (km == null) return 'Enter the km on your dashboard';
                if (km < widget.lastReadingKm) {
                  return 'Can’t be lower than your last reading '
                      '(${formatKm(widget.lastReadingKm)})';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save reading'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
