import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth.dart';
import 'account_state.dart';

/// CU §5.5, AP §9.12.1: where the office is and its hours, and what is
/// owed there, from the home's message of the dues. Unstyled until the design.
class OfficeSheet extends ConsumerWidget {
  const OfficeSheet({super.key, required this.office, this.owed});

  final Office? office;

  /// What the customer owes, as it is written.
  final String? owed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final office = this.office;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          if (owed case final owed?) Text(l10n.customerDuesUnpaid(owed)),
          Text(l10n.customerOfficeTitle),
          if (office == null)
            Text(l10n.customerOfficeUnset)
          else ...[
            Text(l10n.officeNowText(office), key: const Key('office-now')),
            for (final weekday in officeWeek)
              Text(l10n.officeDayText(office, weekday)),
            TextButton(
              key: const Key('office-map'),
              onPressed: () => ref.read(customerAuth.launch)(
                officeMapUri(office.latitude, office.longitude),
              ),
              child: Text(l10n.customerOfficeMap),
            ),
          ],
        ],
      ),
    );
  }
}
