import 'package:equatable/equatable.dart';
import '../../data/models/order_model.dart';
import '../../data/models/user_model.dart';

class OrdersState extends Equatable {
  final List<OrderModel> orders;
  final List<UserModel> drivers;
  final bool isLoading;
  final String? error;
  final String? cancellingOrderId;
  final String? updatingOrderId;

  const OrdersState({
    this.orders = const [],
    this.drivers = const [],
    this.isLoading = false,
    this.error,
    this.cancellingOrderId,
    this.updatingOrderId,
  });

  List<OrderModel> get activeOrders => orders.where((o) => o.status.isActive).toList();

  List<OrderModel> get pastOrders => orders.where((o) => !o.status.isActive).toList();

  OrdersState copyWith({
    List<OrderModel>? orders,
    List<UserModel>? drivers,
    bool? isLoading,
    String? error,
    String? cancellingOrderId,
    String? updatingOrderId,
  }) {
    return OrdersState(
      orders: orders ?? this.orders,
      drivers: drivers ?? this.drivers,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      cancellingOrderId: cancellingOrderId,
      updatingOrderId: updatingOrderId,
    );
  }

  @override
  List<Object?> get props => [orders, drivers, isLoading, error, cancellingOrderId, updatingOrderId];
}
