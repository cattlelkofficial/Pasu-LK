/// Buyer-seller listing enquiry matching `public.enquiries` with listing and
/// participant display summaries.
class SellerEnquiry {
  const SellerEnquiry({
    required this.id,
    required this.buyerId,
    required this.sellerId,
    required this.listingId,
    required this.message,
    required this.enquiryStatus,
    required this.createdAt,
    required this.listingTitle,
    this.listingPriceLkr,
    this.listingDistrict,
    this.listingCity,
    this.buyerName,
    this.sellerName,
    this.viewerId,
  });

  final String id;
  final String buyerId;
  final String sellerId;
  final String listingId;
  final String message;
  final String enquiryStatus;
  final DateTime createdAt;
  final String listingTitle;
  final double? listingPriceLkr;
  final String? listingDistrict;
  final String? listingCity;
  final String? buyerName;
  final String? sellerName;
  final String? viewerId;

  bool get isReceived => viewerId != null && sellerId == viewerId;

  bool get isOpen => enquiryStatus.toLowerCase() == 'open';

  String get counterpartName {
    final candidate = isReceived ? buyerName : sellerName;
    if (candidate != null && candidate.trim().isNotEmpty) {
      return candidate.trim();
    }
    return isReceived ? 'Interested buyer' : 'Seller';
  }

  factory SellerEnquiry.fromJson(
    Map<String, dynamic> json, {
    String? viewerId,
  }) {
    final listing = _extractMap(json['cow_listings']);
    final buyer = _extractMap(json['buyer']);
    final seller = _extractMap(json['seller']);

    return SellerEnquiry(
      id: json['id'] as String? ?? '',
      buyerId: json['buyer_id'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      listingId: json['cow_listing_id'] as String? ?? '',
      message: json['message'] as String? ?? '',
      enquiryStatus: json['enquiry_status'] as String? ?? 'open',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      listingTitle: (listing?['title'] as String?)?.trim().isNotEmpty == true
          ? (listing!['title'] as String).trim()
          : 'Cattle enquiry',
      listingPriceLkr: (listing?['asking_price_lkr'] as num?)?.toDouble(),
      listingDistrict: listing?['district'] as String?,
      listingCity: listing?['city'] as String?,
      buyerName: buyer?['full_name'] as String?,
      sellerName: seller?['full_name'] as String?,
      viewerId: viewerId,
    );
  }

  static Map<String, dynamic>? _extractMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
      return raw.first as Map<String, dynamic>;
    }
    return null;
  }
}
