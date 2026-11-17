import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/network/api_client.dart';
import '../models/coupon_model.dart';
import '../models/order_model.dart';
import '../models/settings_model.dart';
import '../models/user_model.dart';

class AdminRepository {
  final ApiClient apiClient;

  AdminRepository({required this.apiClient});

  Future<List<OrderModel>> getAllOrders() async {
    try {
      final response = await apiClient.dio.get('/api/orders', queryParameters: {'limit': 500});
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((item) => OrderModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<UserModel>> getUsers({String? role}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (role != null) queryParams['role'] = role;
      final response = await apiClient.dio.get('/api/users', queryParameters: queryParams);
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<bool> toggleUserStatus(String id, bool isActive) async {
    try {
      final response = await apiClient.dio.put('/api/users', data: {'id': id, 'isActive': isActive});
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('toggleUserStatus error: $e');
      return false;
    }
  }

  /// رفع صورة منتج أو قسم إلى السيرفر
  Future<String?> uploadImage(String filePath) async {
    try {
      final fileName = filePath.split(RegExp(r'[\\/]')).last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      final res = await apiClient.dio.post('/api/upload', data: formData);
      if (res.statusCode == 200 && res.data is Map && res.data['url'] != null) {
        return res.data['url'] as String;
      }
      return null;
    } catch (e) {
      debugPrint('Image upload failed: $e');
      return null;
    }
  }

  Future<UserModel?> createUser({
    required String name,
    required String phone,
    required String password,
    required String role,
    String? email,
    String? address,
    String? vehicleType,
    String? vehiclePlate,
  }) async {
    try {
      final res = await apiClient.dio.post('/api/users', data: {
        'name': name,
        'phone': phone,
        'password': password,
        'role': role,
        if (email != null && email.isNotEmpty) 'email': email,
        if (address != null && address.isNotEmpty) 'address': address,
        if (role == 'DRIVER') ...{
          if (vehicleType != null && vehicleType.isNotEmpty) 'vehicleType': vehicleType,
          if (vehiclePlate != null && vehiclePlate.isNotEmpty) 'vehiclePlate': vehiclePlate,
        },
      });
      if ((res.statusCode == 200 || res.statusCode == 201) && res.data is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(res.data));
      }
      return null;
    } catch (e) {
      debugPrint('createUser error: $e');
      return null;
    }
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
    try {
      final data = <String, dynamic>{'id': id};
      if (name != null) data['name'] = name;
      if (phone != null) data['phone'] = phone;
      if (password != null && password.isNotEmpty) data['password'] = password;
      if (role != null) data['role'] = role;
      if (isActive != null) data['isActive'] = isActive;
      if (vehicleType != null) data['vehicleType'] = vehicleType;
      if (vehiclePlate != null) data['vehiclePlate'] = vehiclePlate;

      final res = await apiClient.dio.put('/api/users', data: data);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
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
    try {
      final data = {
        'name': name,
        'price': price,
        if (oldPrice != null) 'oldPrice': oldPrice,
        'categoryId': categoryId,
        'image': image ?? '',
        'stock': stock,
        if (unit != null) 'unit': unit,
        if (weight != null) 'weight': weight,
        if (barcode != null) 'barcode': barcode,
        if (sku != null) 'sku': sku,
        'isFeatured': isFeatured,
        'isActive': isActive,
        'isOnSale': isOnSale,
        if (discountType != null) 'discountType': discountType,
        'discountValue': discountValue,
      };

      if (id != null) {
        data['id'] = id;
        final res = await apiClient.dio.put('/api/products', data: data);
        return res.statusCode == 200;
      } else {
        final res = await apiClient.dio.post('/api/products', data: data);
        return res.statusCode == 201;
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      final res = await apiClient.dio.delete('/api/products', queryParameters: {'id': id});
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveCategory({
    String? id,
    required String name,
    String? description,
    String? image,
  }) async {
    try {
      final data = {
        'name': name,
        if (description != null) 'description': description,
        if (image != null) 'image': image,
      };

      if (id != null) {
        data['id'] = id;
        final res = await apiClient.dio.put('/api/categories', data: data);
        return res.statusCode == 200;
      } else {
        final res = await apiClient.dio.post('/api/categories', data: data);
        return res.statusCode == 201;
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCategory(String id) async {
    try {
      final res = await apiClient.dio.delete('/api/categories', queryParameters: {'id': id});
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<List<CouponModel>> getCoupons() async {
    try {
      final response = await apiClient.dio.get('/api/coupons');
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((item) => CouponModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<bool> saveCoupon({
    required String code,
    required String discountType,
    required double discountValue,
    double minOrderAmount = 0.0,
    double? maxDiscount,
  }) async {
    try {
      final res = await apiClient.dio.post('/api/coupons', data: {
        'code': code.toUpperCase(),
        'discountType': discountType,
        'discountValue': discountValue,
        'minOrderAmount': minOrderAmount,
        if (maxDiscount != null) 'maxDiscount': maxDiscount,
      });
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteCoupon(String idOrCode) async {
    try {
      final res = await apiClient.dio.delete('/api/coupons', queryParameters: {'id': idOrCode});
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveSettings(StoreSettingsModel settings) async {
    try {
      final res = await apiClient.dio.put('/api/settings', data: {
        'store_name': settings.storeName,
        'store_subtitle': settings.storeSubtitle,
        'delivery_fee': settings.deliveryFee,
        'min_order_amount': settings.minOrderAmount,
        'free_delivery_threshold': settings.freeDeliveryThreshold,
        'store_address': settings.storeAddress,
        'store_phone': settings.storePhone,
        'whatsapp_number': settings.whatsappNumber,
        'hero_badge': settings.heroBadge,
        'hero_title': settings.heroTitle,
        'hero_subtitle': settings.heroSubtitle,
        'is_store_open': settings.isStoreOpen,
        'store_busy_notice': settings.storeBusyNotice,
        'driver_issue_reasons': settings.driverIssueReasons.join(','),
        'delivery_time_slots': settings.deliveryTimeSlots.join(','),
        'substitution_options': settings.substitutionOptions.join(','),
        'rating_tags': settings.ratingTags.join(','),
      });
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
