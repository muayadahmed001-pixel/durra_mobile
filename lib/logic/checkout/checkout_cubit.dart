import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/constants/abhar_districts.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/orders_repository.dart';
import 'checkout_state.dart';

class CheckoutCubit extends Cubit<CheckoutState> {
  final OrdersRepository ordersRepository;

  CheckoutCubit({required this.ordersRepository}) : super(const CheckoutState()) {
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final s = await ordersRepository.getStoreSettings();
      emit(state.copyWith(settings: s));
    } catch (_) {}
  }

  void initUserData({
    required String name,
    required String phone,
    String? address,
  }) {
    emit(state.copyWith(
      customerName: name,
      customerPhone: phone,
      deliveryAddress: address ?? state.deliveryAddress,
    ));
  }

  void setStep(int step) {
    if (step >= 1 && step <= 3) {
      emit(state.copyWith(currentStep: step));
    }
  }

  void reset() {
    emit(state.copyWith(
      currentStep: 1,
      isSubmitting: false,
      submitError: null,
      clearAppliedCoupon: true,
      couponCodeInput: '',
    ));
  }

  void updateContact({required String name, required String phone}) {
    emit(state.copyWith(customerName: name, customerPhone: phone));
  }

  void updateAddress(String address) {
    emit(state.copyWith(deliveryAddress: address));
  }

  void selectDistrict(AbharDistrict district) {
    final currentAddress = state.deliveryAddress;
    final newAddress = currentAddress.isEmpty || currentAddress.contains('حي')
        ? '${district.name}، أبحر'
        : currentAddress;

    emit(state.copyWith(
      selectedDistrict: district,
      latitude: district.lat,
      longitude: district.lng,
      deliveryAddress: newAddress,
    ));
  }

  void setLocation({required double lat, required double lng, String? addressName}) {
    emit(state.copyWith(
      latitude: lat,
      longitude: lng,
      deliveryAddress: addressName ?? state.deliveryAddress,
    ));
  }

  void setPaymentMethod(String method) {
    emit(state.copyWith(paymentMethod: method));
  }

  void setDeliveryTimeSlot(String slot) {
    emit(state.copyWith(deliveryTimeSlot: slot));
  }

  void setSubstitutionPreference(String pref) {
    emit(state.copyWith(substitutionPreference: pref));
  }

  void setNotes(String notes) {
    emit(state.copyWith(notes: notes));
  }

  void updateCouponInput(String code) {
    emit(state.copyWith(couponCodeInput: code));
  }

  Future<bool> applyCoupon(String code) async {
    if (code.trim().isEmpty) return false;
    emit(state.copyWith(isValidatingCoupon: true, couponError: null));
    try {
      final coupon = await ordersRepository.validateCoupon(code.trim());
      emit(state.copyWith(
        appliedCoupon: coupon,
        isValidatingCoupon: false,
        couponError: null,
      ));
      return true;
    } catch (e) {
      emit(state.copyWith(
        isValidatingCoupon: false,
        couponError: e.toString().replaceAll('Exception: ', ''),
      ));
      return false;
    }
  }

  void removeCoupon() {
    emit(state.copyWith(clearAppliedCoupon: true, couponCodeInput: ''));
  }

  Future<OrderModel?> submitOrder(List<CartItemModel> items) async {
    if (items.isEmpty) {
      emit(state.copyWith(submitError: 'السلة فارغة'));
      return null;
    }

    if (!state.settings.isStoreOpen) {
      emit(state.copyWith(submitError: state.settings.storeBusyNotice));
      return null;
    }

    emit(state.copyWith(isSubmitting: true, submitError: null));

    try {
      final combinedNotes = [
        if (state.deliveryTimeSlot.isNotEmpty) 'وقت التوصيل: ${state.deliveryTimeSlot}',
        if (state.substitutionPreference.isNotEmpty) 'الاستبدال: ${state.substitutionPreference}',
        if (state.notes.trim().isNotEmpty) 'ملاحظات: ${state.notes.trim()}',
      ].join(' | ');

      final order = await ordersRepository.createOrder(
        customerName: state.customerName,
        customerPhone: state.customerPhone,
        deliveryAddress: state.deliveryAddress,
        deliveryLatitude: state.latitude,
        deliveryLongitude: state.longitude,
        notes: combinedNotes.isNotEmpty ? combinedNotes : null,
        couponCode: state.appliedCoupon?.code,
        paymentMethod: 'CASH',
        items: items,
      );

      emit(state.copyWith(isSubmitting: false, submittedOrder: order));
      return order;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        submitError: e.toString().replaceAll('Exception: ', ''),
      ));
      return null;
    }
  }
}
