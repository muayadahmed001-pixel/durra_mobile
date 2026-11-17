import 'package:equatable/equatable.dart';
import '../../data/models/category_model.dart';
import '../../data/models/coupon_model.dart';
import '../../data/models/order_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/settings_model.dart';
import '../../data/models/user_model.dart';

class AdminState extends Equatable {
  final List<OrderModel> orders;
  final List<ProductModel> products;
  final List<CategoryModel> categories;
  final List<UserModel> users;
  final List<CouponModel> coupons;
  final StoreSettingsModel settings;
  final bool isLoading;
  final String? error;

  const AdminState({
    this.orders = const [],
    this.products = const [],
    this.categories = const [],
    this.users = const [],
    this.coupons = const [],
    this.settings = const StoreSettingsModel(),
    this.isLoading = false,
    this.error,
  });

  double get totalRevenue => orders
      .where((o) => o.status == OrderStatus.delivered)
      .fold(0.0, (sum, o) => sum + o.total);

  int get totalOrdersCount => orders.length;

  int get pendingOrdersCount =>
      orders.where((o) => o.status == OrderStatus.pending).length;

  int get preparingOrdersCount => orders
      .where((o) =>
          o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing)
      .length;

  int get readyOrdersCount => orders
      .where((o) =>
          o.status == OrderStatus.ready || o.status == OrderStatus.assigned)
      .length;

  int get deliveredOrdersCount =>
      orders.where((o) => o.status == OrderStatus.delivered).length;

  double get averageOrderValue => deliveredOrdersCount > 0
      ? totalRevenue / deliveredOrdersCount
      : 0.0;

  AdminState copyWith({
    List<OrderModel>? orders,
    List<ProductModel>? products,
    List<CategoryModel>? categories,
    List<UserModel>? users,
    List<CouponModel>? coupons,
    StoreSettingsModel? settings,
    bool? isLoading,
    String? error,
  }) {
    return AdminState(
      orders: orders ?? this.orders,
      products: products ?? this.products,
      categories: categories ?? this.categories,
      users: users ?? this.users,
      coupons: coupons ?? this.coupons,
      settings: settings ?? this.settings,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        orders,
        products,
        categories,
        users,
        coupons,
        settings,
        isLoading,
        error,
      ];
}
