import 'package:share_plus/share_plus.dart';

import '../../models/club_badge.dart';

/// Opens Android's share sheet with a short line about [badge]
/// (WhatsApp, Messenger, Facebook…). Text only for now; a picture of the
/// medal can come later.
Future<void> shareBadge(ClubBadge badge, String carName) {
  return SharePlus.instance.share(
    ShareParams(
      text:
          'I just earned "${badge.title}" in the EV Club with my $carName. '
          '${badge.description}',
    ),
  );
}
