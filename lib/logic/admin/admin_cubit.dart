import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/category_model.dart';
import '../../data/models/coupon_model.dart';
import '../../data/models/order_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/settings_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/orders_repository.dart';
import '../../data/repositories/products_repository.dart';
import 'admin_state.dart';

class AdminCubit extends Cubit<AdminState> {
  final AdminRepository adminRepository;
  final ProductsRepository productsRepository;
  final OrdersRepository ordersRepository;

  AdminCubit({
    required this.adminRepository,
    required this.productsRepository,
    required this.ordersRepository,
  }) : super(const AdminState());

  void clearError() {
    if (state.error != null) {
      emit(state.copyWith(error: null));
    }
  }

  Future<void> fetchAllData({bool silent = false}) async {
    if (!silent) emit(state.copyWith(isLoading: true, error: null));
    try {
      final results = await Future.wait([
        adminRepository.getAllOrders(),
        productsRepository.getProducts(limit: 500),
        productsRepository.getCategories(),
        adminRepository.getUsers(),
        adminRepository.getCoupons(),
        ordersRepository.getStoreSettings(),
      ]);

      emit(state.copyWith(
        orders: results[0] as List<OrderModel>,
        products: results[1] as List<ProductModel>,
        categories: results[2] as List<CategoryModel>,
        users: results[3] as List<UserModel>,
        coupons: results[4] as List<CouponModel>,
        settings: results[5] as StoreSettingsModel,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> toggleUserStatus(String id, bool isActive) async {
    final updatedUsers = state.users.map((u) {
      if (u.id == id) {
        return u.copyWith(isActive: isActive);
      }
      return u;
    }).toList();
    emit(state.copyWith(users: updatedUsers));

    final success = await adminRepository.toggleUserStatus(id, isActive);
    if (!success) {
      final reverted = state.users.map((u) {
        if (u.id == id) {
          return u.copyWith(isActive: !isActive);
        }
        return u;
      }).toList();
      emit(state.copyWith(users: reverted, error: 'تعذر تحديث حالة المستخدم'));
    }
  }

  Future<bool> createUser({
    required String name,
    required String phone,
    required String password,
    required String role,
    String? email,
    String? address,
    String? vehicleType,
    String? vehiclePlate,
  }) async {
    final createdUser = await adminRepository.createUser(
      name: name,
      phone: phone,
      password: password,
      role: role,
      email: email,
      address: address,
      vehicleType: vehicleType,
      vehiclePlate: vehiclePlate,
    );
    if (createdUser != null) {
      // Optimistic instant UI update: prepend newly created user
      final updatedList = [
        createdUser,
        ...state.users.where((u) => u.id != createdUser.id && u.phone != createdUser.phone),
      ];
      emit(state.copyWith(users: updatedList));
      await fetchAllData(silent: true);
      return true;
    }
    return false;
  }

  Future<bool> updateUser({
    required String id,
    String? name,
    String? phone,
    String? password,
    String? role,
    String? vehicleType,
    String? vehiclePlate,
    bool? isActive,
  }) async {
    final ok = await adminRepository.updateUser(
      id: id,
      name: name,
      phone: phone,
      password: password,
      role: role,
      vehicleType: vehicleType,
      vehiclePlate: vehiclePlate,
      isActive: isActive,
    );
    if (ok) {
      await fetchAllData();
    }
    return ok;
  }

  Future<bool> saveProduct({
    String? id,
    required String name,
    required double price,
    double? oldPrice,
    required String categoryId,
    String? image,
    int stock = -1,
    String? unit,
    String? weight,
    String? barcode,
    String? sku,
    bool isFeatured = false,
    bool isActive = true,
    bool isOnSale = false,
    String? discountType,
    double discountValue = 0,
  }) async {
    final ok = await adminRepository.saveProduct(
      id: id,
      name: name,
      price: price,
      oldPrice: oldPrice,
      categoryId: categoryId,
      image: image,
      stock: stock,
      unit: unit,
      weight: weight,
      barcode: barcode,
      sku: sku,
      isFeatured: isFeatured,
      isActive: isActive,
      isOnSale: isOnSale,
      discountType: discountType,
      discountValue: discountValue,
    );
    if (ok) await fetchAllData();
    return ok;
  }

  Future<void> toggleProductActive(String id, bool isActive) async {
    final updated = state.products.map((p) {
      if (p.id == id) {
        return p.copyWith(isActive: isActive);
      }
      return p;
    }).toList();
    emit(state.copyWith(products: updated));

    final target = state.products.firstWhere((p) => p.id == id);
    await adminRepository.saveProduct(
      id: id,
      name: target.name,
      price: target.price,
      categoryId: target.categoryId,
      isActive: isActive,
    );
  }

  Future<String?> uploadImage(String filePath) async {
    return await adminRepository.uploadImage(filePath);
  }

  Future<bool> deleteProduct(String id) async {
    final ok = await adminRepository.deleteProduct(id);
    if (ok) await fetchAllData();
    return ok;
  }

  Future<bool> saveCategory({
    String? id,
    required String name,
    String? description,
    String? image,
  }) async {
    final ok = await adminRepository.saveCategory(
      id: id,
      name: name,
      description: description,
      image: image,
    );
    if (ok) await fetchAllData();
    return ok;
  }

  Future<bool> deleteCategory(String id) async {
    final ok = await adminRepository.deleteCategory(id);
    if (ok) await fetchAllData();
    return ok;
  }

  Future<bool> saveCoupon({
    required String code,
    required String discountType,
    required double discountValue,
    double minOrderAmount = 0.0,
    double? maxDiscount,
  }) async {
    final ok = await adminRepository.saveCoupon(
      code: code,
      discountType: discountType,
      discountValue: discountValue,
      minOrderAmount: minOrderAmount,
      maxDiscount: maxDiscount,
    );
    if (ok) await fetchAllData();
    return ok;
  }

  Future<bool> deleteCoupon(String idOrCode) async {
    final ok = await adminRepository.deleteCoupon(idOrCode);
    if (ok) await fetchAllData();
    return ok;
  }

  Future<bool> saveSettings(StoreSettingsModel settings) async {
    final ok = await adminRepository.saveSettings(settings);
    if (ok) {
      emit(state.copyWith(settings: settings));
    }
    return ok;
  }
}
