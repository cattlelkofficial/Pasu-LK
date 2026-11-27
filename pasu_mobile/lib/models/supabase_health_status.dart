/// Live connectivity diagnostic result for the Pasu Supabase backend.
class SupabaseHealthStatus {
  const SupabaseHealthStatus({
    required this.isConfigured,
    required this.host,
    required this.isReachable,
    required this.hasActiveSession,
    required this.checkedAt,
    this.approvedListingCount,
    this.supportEmail,
    this.listingRequiresApproval,
    this.maxListingImages,
    this.errorMessage,
  });

  final bool isConfigured;
  final String host;
  final bool isReachable;
  final bool hasActiveSession;
  final DateTime checkedAt;
  final int? approvedListingCount;
  final String? supportEmail;
  final bool? listingRequiresApproval;
  final int? maxListingImages;
  final String? errorMessage;
}
