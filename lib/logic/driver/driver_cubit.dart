import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/driver_repository.dart';
import 'driver_state.dart';

class DriverCubit extends Cubit<DriverState> {
  final DriverRepository driverRepository;

  DriverCubit({required this.driverRepository}) : super(const DriverState());

  void clearError() {
    if (state.error != null) {
      emit(state.copyWith(error: null));
    }
  }

  Future<void> fetchOrders({bool silent = false}) async {
    if (!silent) emit(state.copyWith(isLoading: true, error: null));
    try {
      final orders = await driverRepository.getDriverOrders();
      emit(state.copyWith(orders: orders, isLoading: false, error: null));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<bool> updateStatus(String orderId, OrderStatus status) async {
    emit(state.copyWith(updatingOrderId: orderId));
    try {
      final updated = await driverRepository.updateOrderStatus(
        orderId: orderId,
        status: status.toServerString(),
      );

      final list = List<OrderModel>.from(state.orders);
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

  Future<void> toggleAvailability(String driverId, bool isAvailable) async {
    emit(state.copyWith(isAvailable: isAvailable));
    await driverRepository.setAvailability(driverId: driverId, isAvailable: isAvailable);
  }

  Future<void> sendLocation(double lat, double lng) async {
    await driverRepository.updateLocation(latitude: lat, longitude: lng);
  }
}
