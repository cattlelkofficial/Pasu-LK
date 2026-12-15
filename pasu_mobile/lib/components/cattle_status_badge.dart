import 'package:material_ui/material_ui.dart';

import '../widgets/pasu_badge.dart';

/// Semantic badge displaying a cattle listing lifecycle status consistently.
class CattleListingStatusBadge extends StatelessWidget {
  const CattleListingStatusBadge({
    super.key,
    required this.status,
    this.compact = true,
  });

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final (label, tone, icon) = switch (normalized) {
      'approved' || 'available' => (
        'Approved',
        PasuBadgeTone.success,
        Icons.check_circle_outline_rounded,
      ),
      'pending' => (
        'Pending review',
        PasuBadgeTone.warning,
        Icons.schedule_rounded,
      ),
      'draft' => ('Draft', PasuBadgeTone.neutral, Icons.edit_note_rounded),
      'inactive' => (
        'Hidden',
        PasuBadgeTone.neutral,
        Icons.visibility_off_outlined,
      ),
      'sold' => ('Sold', PasuBadgeTone.primary, Icons.verified_outlined),
      'rejected' => (
        'Needs edits',
        PasuBadgeTone.error,
        Icons.warning_amber_rounded,
      ),
      _ => (status, PasuBadgeTone.neutral, Icons.info_outline_rounded),
    };

    return PasuBadge(label: label, tone: tone, icon: icon, compact: compact);
  }
}
