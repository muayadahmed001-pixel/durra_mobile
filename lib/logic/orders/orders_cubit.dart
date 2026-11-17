import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/orders_repository.dart';
import 'orders_state.dart';

class OrdersCubit extends Cubit<OrdersState> {
  final OrdersRepository ordersRepository;

  OrdersCubit({required this.ordersRepository}) : super(const OrdersState());

  void clearError() {
    if (state.error != null) {
      emit(state.copyWith(error: null));
    }
  }

  Future<void> fetchOrders({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(isLoading: true, error: null));
    }
    try {
      final orders = await ordersRepository.getOrders();
      emit(state.copyWith(orders: orders, isLoading: false, error: null));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> fetchDrivers() async {
    try {
      final drivers = await ordersRepository.getDrivers();
      emit(state.copyWith(drivers: drivers));
    } catch (_) {}
  }

  Future<bool> updateOrderStatus({
    required String orderId,
    required String status,
    String? driverId,
    double? deliveryFee,
    String? note,
  }) async {
    emit(state.copyWith(updatingOrderId: orderId));
    try {
      final updated = await ordersRepository.updateOrderStatus(
        orderId: orderId,
        status: status,
        driverId: driverId,
        deliveryFee: deliveryFee,
        note: note,
      );

      final list = List.of(state.orders);
      final index = list.indexWhere((o) => o.id == orderId);
      if (index >= 0) {
        list[index] = updated;
      }
      emit(state.copyWith(orders: list, updatingOrderId: null));
      return true;
    } catch (e) {
      emit(state.copyWith(
        updatingOrderId: null,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
      return false;
    }
  }

  Future<bool> cancelOrder(String orderId, {String reason = 'طلب العميل الإلغاء'}) async {
    emit(state.copyWith(cancellingOrderId: orderId));
    try {
      final updated = await ordersRepository.cancelOrder(orderId, reason);
      final list = List.of(state.orders);
      final index = list.indexWhere((o) => o.id == orderId);
      if (index >= 0) {
        list[index] = updated;
      }
      emit(state.copyWith(orders: list, cancellingOrderId: null));
      return true;
    } catch (e) {
      emit(state.copyWith(
        cancellingOrderId: null,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
      return false;
    }
  }
}
