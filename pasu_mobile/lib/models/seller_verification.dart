/// Seller verification request row matching `public.seller_verification_requests`.
class SellerVerificationRequest {
  const SellerVerificationRequest({
    required this.id,
    required this.userId,
    required this.status,
    this.note = '',
    this.rejectionReason,
    this.reviewedAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String status;
  final String note;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isApproved => status == 'approved';

  factory SellerVerificationRequest.fromJson(Map<String, dynamic> json) {
    final rawDocs = json['documents'];
    var note = '';
    if (rawDocs is Map<String, dynamic> && rawDocs['note'] is String) {
      note = (rawDocs['note'] as String).trim();
    }

    return SellerVerificationRequest(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      note: note,
      rejectionReason: json['rejection_reason'] as String?,
      reviewedAt: _parseDate(json['reviewed_at']),
      createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Combined seller badge & latest verification request state.
class SellerVerificationState {
  const SellerVerificationState({required this.isVerified, this.latestRequest});

  final bool isVerified;
  final SellerVerificationRequest? latestRequest;

  bool get hasPendingRequest => latestRequest?.isPending ?? false;
}
