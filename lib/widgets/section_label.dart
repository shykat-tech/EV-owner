import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// A small heading above a group of fields or chips ("Brand", "Expiry date").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}
