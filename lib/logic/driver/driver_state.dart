import 'package:equatable/equatable.dart';
import '../../data/models/order_model.dart';

class DriverState extends Equatable {
  final List<OrderModel> orders;
  final bool isAvailable;
  final bool isLoading;
  final String? error;
  final String? updatingOrderId;

  const DriverState({
    this.orders = const [],
    this.isAvailable = true,
    this.isLoading = false,
    this.error,
    this.updatingOrderId,
  });

  List<OrderModel> get activeOrders => orders
      .where((o) =>
          o.status == OrderStatus.assigned ||
          o.status == OrderStatus.pickedUp ||
          o.status == OrderStatus.onTheWay)
      .toList();

  List<OrderModel> get completedOrders =>
      orders.where((o) => o.status == OrderStatus.delivered).toList();

  double get totalCashCollected => completedOrders
      .where((o) => o.paymentMethod == 'CASH')
      .fold(0.0, (sum, o) => sum + o.total);

  DriverState copyWith({
    List<OrderModel>? orders,
    bool? isAvailable,
    bool? isLoading,
    String? error,
    String? updatingOrderId,
  }) {
    return DriverState(
      orders: orders ?? this.orders,
      isAvailable: isAvailable ?? this.isAvailable,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      updatingOrderId: updatingOrderId,
    );
  }

  @override
  List<Object?> get props => [orders, isAvailable, isLoading, error, updatingOrderId];
}
