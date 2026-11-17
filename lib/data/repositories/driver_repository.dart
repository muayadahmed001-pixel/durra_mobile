import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../models/order_model.dart';

class DriverRepository {
  final ApiClient apiClient;

  DriverRepository({required this.apiClient});

  Future<List<OrderModel>> getDriverOrders() async {
    try {
      final response = await apiClient.dio.get(
        '/api/orders',
        queryParameters: {'role': 'DRIVER', 'limit': 500},
      );

      if (response.statusCode == 200 && response.data is List) {
        final list = response.data as List;
        return list
            .map((item) => OrderModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'فشل تحميل طلبات التوصيل')
          : 'تعذر الاتصال بالخادم';
      throw Exception(errorMsg);
    }
  }

  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/orders',
        data: {
          'id': orderId,
          'status': status,
        },
      );

      if (response.statusCode == 200 && response.data is Map) {
        return OrderModel.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw Exception(response.data['error'] ?? 'فشل تحديث حالة الطلب');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'تعذر تحديث حالة التوصيل')
          : 'تعذر الاتصال بالخادم';
      throw Exception(errorMsg);
    }
  }

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      await apiClient.dio.post(
        '/api/driver/location',
        data: {
          'latitude': latitude,
          'longitude': longitude,
        },
      );
    } catch (_) {
      // Ignored for background updates
    }
  }

  Future<bool> setAvailability({
    required String driverId,
    required bool isAvailable,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/users',
        data: {
          'id': driverId,
          'isAvailable': isAvailable,
        },
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
