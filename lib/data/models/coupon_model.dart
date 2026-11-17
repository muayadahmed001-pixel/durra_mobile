class CouponModel {
  final String id;
  final String code;
  final String discountType; // "PERCENTAGE" or "FIXED"
  final double discountValue;
  final double minOrderAmount;
  final double? maxDiscount;

  const CouponModel({
    this.id = '',
    required this.code,
    required this.discountType,
    required this.discountValue,
    this.minOrderAmount = 0.0,
    this.maxDiscount,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      discountType: json['discountType']?.toString() ?? 'FIXED',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      minOrderAmount: (json['minOrderAmount'] as num?)?.toDouble() ?? 0.0,
      maxDiscount: (json['maxDiscount'] as num?)?.toDouble(),
    );
  }

  double calculateDiscount(double subtotal) {
    if (subtotal < minOrderAmount) return 0.0;
    double d = discountType == 'PERCENTAGE'
        ? (subtotal * discountValue / 100)
        : discountValue;
    if (maxDiscount != null && maxDiscount! > 0) {
      d = d > maxDiscount! ? maxDiscount! : d;
    }
    return d > subtotal ? subtotal : d;
  }
}
