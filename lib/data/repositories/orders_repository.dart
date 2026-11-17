import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../models/cart_item_model.dart';
import '../models/coupon_model.dart';
import '../models/order_model.dart';
import '../models/settings_model.dart';
import '../models/user_model.dart';

class OrdersRepository {
  final ApiClient apiClient;

  OrdersRepository({required this.apiClient});

  Future<OrderModel> createOrder({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String? notes,
    String? couponCode,
    String paymentMethod = 'CASH',
    required List<CartItemModel> items,
  }) async {
    try {
      final itemsPayload = items
          .map((item) => {
                'productId': item.product.id,
                'quantity': item.quantity,
                if (item.notes != null) 'notes': item.notes,
              })
          .toList();

      final response = await apiClient.dio.post(
        '/api/orders',
        data: {
          'customerName': customerName.trim(),
          'customerPhone': customerPhone.trim(),
          'deliveryAddress': deliveryAddress.trim(),
          if (deliveryLatitude != null) 'deliveryLatitude': deliveryLatitude,
          if (deliveryLongitude != null) 'deliveryLongitude': deliveryLongitude,
          if (notes != null && notes.isNotEmpty) 'notes': notes.trim(),
          if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode.trim(),
          'paymentMethod': paymentMethod,
          'items': itemsPayload,
        },
      );

      if (response.statusCode == 201 && response.data is Map) {
        return OrderModel.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data['error'] ?? 'فشل في إنشاء الطلب');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'فشل في إرسال الطلب')
          : 'تعذر الاتصال بالخادم، يرجى المحاولة لاحقاً';
      throw Exception(errorMsg);
    }
  }

  Future<List<OrderModel>> getOrders({String? status}) async {
    try {
      final queryParams = <String, dynamic>{'limit': 500};
      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }

      final response = await apiClient.dio.get(
        '/api/orders',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data is List) {
        final list = response.data as List;
        return list
            .map((item) => OrderModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return []; // Guest or not logged in yet
      }
      return []; // Return clean empty list during network transitions
    } catch (_) {
      return [];
    }
  }

  Future<OrderModel> cancelOrder(String orderId, String reason) async {
    try {
      final response = await apiClient.dio.put(
        '/api/orders',
        data: {
          'id': orderId,
          'status': 'CANCELLED',
          'cancelReason': reason,
        },
      );

      if (response.statusCode == 200 && response.data is Map) {
        return OrderModel.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data['error'] ?? 'تعذر إلغاء الطلب');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'فشل في إلغاء الطلب')
          : 'تعذر الاتصال بالخادم';
      throw Exception(errorMsg);
    }
  }

  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required String status,
    String? driverId,
    double? deliveryFee,
    String? note,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/orders',
        data: {
          'id': orderId,
          'status': status,
          if (driverId != null) 'driverId': driverId,
          if (deliveryFee != null) 'deliveryFee': deliveryFee,
          if (note != null) 'note': note,
        },
      );

      if (response.statusCode == 200 && response.data is Map) {
        return OrderModel.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data['error'] ?? 'فشل في تحديث حالة الطلب');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'تعذر تحديث الطلب')
          : 'تعذر الاتصال بالخادم';
      throw Exception(errorMsg);
    }
  }

  Future<List<UserModel>> getDrivers() async {
    try {
      final response = await apiClient.dio.get(
        '/api/users',
        queryParameters: {'role': 'DRIVER'},
      );

      if (response.statusCode == 200 && response.data is List) {
        final list = response.data as List;
        return list
            .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<CouponModel> validateCoupon(String code) async {
    try {
      final response = await apiClient.dio.get(
        '/api/coupons',
        queryParameters: {'code': code.trim().toUpperCase()},
      );

      if (response.statusCode == 200 && response.data is Map) {
        return CouponModel.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data['error'] ?? 'كود الخصم غير صالح');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'كود الخصم غير صالح أو منتهي')
          : 'فشل التحقق من الكوبون';
      throw Exception(errorMsg);
    }
  }

  Future<StoreSettingsModel> getStoreSettings() async {
    try {
      final response = await apiClient.dio.get('/api/settings');
      if (response.statusCode == 200 && response.data is Map) {
        return StoreSettingsModel.fromJson(response.data as Map<String, dynamic>);
      }
      return const StoreSettingsModel();
    } catch (_) {
      return const StoreSettingsModel();
    }
  }
}
