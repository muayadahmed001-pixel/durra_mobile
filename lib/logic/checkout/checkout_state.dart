import 'package:equatable/equatable.dart';
import '../../core/constants/abhar_districts.dart';
import '../../data/models/coupon_model.dart';
import '../../data/models/order_model.dart';
import '../../data/models/settings_model.dart';

class CheckoutState extends Equatable {
  final int currentStep; // 1, 2, 3
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final AbharDistrict? selectedDistrict;
  final double? latitude;
  final double? longitude;
  final String notes;
  final String deliveryTimeSlot;
  final String substitutionPreference;
  final String paymentMethod; // 'CASH', 'CARD', 'WALLET'
  final String couponCodeInput;
  final CouponModel? appliedCoupon;
  final bool isValidatingCoupon;
  final String? couponError;
  final StoreSettingsModel settings;
  final bool isSubmitting;
  final String? submitError;
  final OrderModel? submittedOrder;

  const CheckoutState({
    this.currentStep = 1,
    this.customerName = '',
    this.customerPhone = '',
    this.deliveryAddress = '',
    this.selectedDistrict,
    this.latitude,
    this.longitude,
    this.notes = '',
    this.deliveryTimeSlot = 'توصيل سريع',
    this.substitutionPreference = 'الاتصال بي للاستبدال',
    this.paymentMethod = 'CASH',
    this.couponCodeInput = '',
    this.appliedCoupon,
    this.isValidatingCoupon = false,
    this.couponError,
    this.settings = const StoreSettingsModel(),
    this.isSubmitting = false,
    this.submitError,
    this.submittedOrder,
  });

  double calculateDiscount(double subtotal) {
    if (appliedCoupon == null) return 0.0;
    return appliedCoupon!.calculateDiscount(subtotal);
  }

  double calculateDeliveryFee(double subtotal) {
    // Non-free delivery is determined by staff upon order receipt, so checkout fee is 0 initially
    return 0.0;
  }

  bool isFreeDelivery(double subtotal) {
    return settings.isFreeDelivery(subtotal);
  }

  double calculateTotal(double subtotal) {
    final fee = calculateDeliveryFee(subtotal);
    final disc = calculateDiscount(subtotal);
    final grand = subtotal + fee - disc;
    return grand > 0 ? grand : 0.0;
  }

  bool isMinimumMet(double subtotal) {
    return true; // No minimum order restriction - customers can order any amount
  }

  CheckoutState copyWith({
    int? currentStep,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    AbharDistrict? selectedDistrict,
    double? latitude,
    double? longitude,
    String? notes,
    String? deliveryTimeSlot,
    String? substitutionPreference,
    String? paymentMethod,
    String? couponCodeInput,
    CouponModel? appliedCoupon,
    bool clearAppliedCoupon = false,
    bool? isValidatingCoupon,
    String? couponError,
    StoreSettingsModel? settings,
    bool? isSubmitting,
    String? submitError,
    OrderModel? submittedOrder,
  }) {
    return CheckoutState(
      currentStep: currentStep ?? this.currentStep,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      selectedDistrict: selectedDistrict ?? this.selectedDistrict,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notes: notes ?? this.notes,
      deliveryTimeSlot: deliveryTimeSlot ?? this.deliveryTimeSlot,
      substitutionPreference: substitutionPreference ?? this.substitutionPreference,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      couponCodeInput: couponCodeInput ?? this.couponCodeInput,
      appliedCoupon: clearAppliedCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      isValidatingCoupon: isValidatingCoupon ?? this.isValidatingCoupon,
      couponError: couponError,
      settings: settings ?? this.settings,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: submitError,
      submittedOrder: submittedOrder ?? this.submittedOrder,
    );
  }

  @override
  List<Object?> get props => [
        currentStep,
        customerName,
        customerPhone,
        deliveryAddress,
        selectedDistrict,
        latitude,
        longitude,
        deliveryTimeSlot,
        substitutionPreference,
        paymentMethod,
        appliedCoupon,
        isValidatingCoupon,
        couponError,
        isSubmitting,
        submitError,
        submittedOrder,
      ];
}
