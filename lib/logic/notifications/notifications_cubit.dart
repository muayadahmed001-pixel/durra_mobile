import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/services/realtime_service.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notifications_repository.dart';
import 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  final NotificationsRepository notificationsRepository;
  StreamSubscription<NotificationModel>? _realtimeSubscription;

  NotificationsCubit({required this.notificationsRepository})
      : super(const NotificationsState()) {
    _subscribeToRealtime();
  }

  void _subscribeToRealtime() {
    _realtimeSubscription?.cancel();
    _realtimeSubscription =
        RealtimeService.instance.notificationStream.listen((notification) {
      addNotification(notification);
    });
  }

  Future<void> loadNotifications(String userId) async {
    emit(state.copyWith(status: NotificationsStatus.loading));
    try {
      final result =
          await notificationsRepository.getNotifications(userId: userId);
      emit(state.copyWith(
        status: NotificationsStatus.loaded,
        notifications: result.notifications,
        unreadCount: result.unreadCount,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NotificationsStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  void addNotification(NotificationModel notification) {
    // Check if duplicate
    final existingIndex =
        state.notifications.indexWhere((n) => n.id == notification.id);
    if (existingIndex >= 0) return;

    final updated = [notification, ...state.notifications];
    emit(state.copyWith(
      notifications: updated,
      unreadCount: state.unreadCount + 1,
      status: NotificationsStatus.loaded,
    ));
  }

  Future<void> markAsRead(String notificationId, {String? userId}) async {
    // Optimistic update
    final updated = state.notifications.map((n) {
      if (n.id == notificationId) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();

    final newUnread = (state.unreadCount - 1).clamp(0, 999);
    emit(state.copyWith(notifications: updated, unreadCount: newUnread));

    await notificationsRepository.markAsRead(
      notificationId: notificationId,
      userId: userId,
    );
  }

  Future<void> markAllAsRead(String userId) async {
    final updated =
        state.notifications.map((n) => n.copyWith(isRead: true)).toList();
    emit(state.copyWith(notifications: updated, unreadCount: 0));

    await notificationsRepository.markAllAsRead(userId: userId);
  }

  @override
  Future<void> close() {
    _realtimeSubscription?.cancel();
    return super.close();
  }
}
