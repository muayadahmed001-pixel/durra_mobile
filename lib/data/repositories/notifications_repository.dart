import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../models/notification_model.dart';

class NotificationsRepository {
  final ApiClient apiClient;

  NotificationsRepository({required this.apiClient});

  Future<({List<NotificationModel> notifications, int unreadCount})>
      getNotifications({
    required String userId,
  }) async {
    try {
      final response = await apiClient.dio.get(
        '/api/notifications',
        queryParameters: {'userId': userId},
      );

      if (response.statusCode == 200 && response.data is Map) {
        final data = response.data as Map<String, dynamic>;
        final rawList = data['notifications'] as List? ?? [];
        final notifications = rawList
            .map((item) =>
                NotificationModel.fromJson(item as Map<String, dynamic>))
            .toList();
        final unreadCount = data['unreadCount'] as int? ?? 0;
        return (notifications: notifications, unreadCount: unreadCount);
      }

      return (notifications: <NotificationModel>[], unreadCount: 0);
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response!.data as Map)['error']?.toString()
          : e.message;
      throw Exception(errorMsg ?? 'فشل في تحميل الإشعارات');
    } catch (e) {
      throw Exception('فشل في تحميل الإشعارات: $e');
    }
  }

  Future<bool> markAsRead({
    required String notificationId,
    String? userId,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/notifications',
        data: {
          'id': notificationId,
          if (userId != null) 'userId': userId,
        },
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markAllAsRead({
    required String userId,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/notifications',
        data: {
          'userId': userId,
          'markAll': true,
        },
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
