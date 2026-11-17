import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/notification_model.dart';
import '../../../logic/auth/auth_bloc.dart';
import '../../../logic/auth/auth_state.dart';
import '../../../logic/notifications/notifications_cubit.dart';
import '../../../logic/notifications/notifications_state.dart';
import '../orders/orders_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'مركز الإشعارات',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              if (authState is! Authenticated) return const SizedBox.shrink();

              return BlocBuilder<NotificationsCubit, NotificationsState>(
                builder: (context, notifState) {
                  if (notifState.unreadCount == 0) return const SizedBox.shrink();

                  return TextButton(
                    onPressed: () {
                      context
                          .read<NotificationsCubit>()
                          .markAllAsRead(authState.user.id);
                    },
                    child: const Text(
                      'تحديد الكل كمقروء',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, authState) {
          if (authState is! Authenticated) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Iconsax.notification_bing,
                    size: 64,
                    color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'سجل دخولك لعرض إشعارات طلباتك وتحديثات المتجر',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final userId = authState.user.id;

          return BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              if (state.status == NotificationsStatus.loading &&
                  state.notifications.isEmpty) {
                return const Center(child: CircularProgressIndicator.adaptive());
              }

              if (state.notifications.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () =>
                      context.read<NotificationsCubit>().loadNotifications(userId),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.65,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Iconsax.notification_status,
                                  size: 40,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'لا توجد إشعارات حالياً',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'ستظهر هنا إشعارات حالة طلباتك والعروض الخاصة لحظة بلحظة',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : AppColors.lightMutedText,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () =>
                    context.read<NotificationsCubit>().loadNotifications(userId),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: state.notifications.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = state.notifications[index];
                    return _NotificationTile(
                      notification: item,
                      onTap: () {
                        if (!item.isRead) {
                          context
                              .read<NotificationsCubit>()
                              .markAsRead(item.id, userId: userId);
                        }
                        if (item.orderId != null && item.orderId!.isNotEmpty) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const OrdersScreen(),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  IconData _getIconForType(String type) {
    switch (type.toUpperCase()) {
      case 'ORDER_STATUS_CHANGE':
        return Iconsax.box_tick;
      case 'DRIVER_ASSIGNED':
      case 'ORDER_ASSIGNED':
        return Iconsax.truck_fast;
      case 'NEW_ORDER':
        return Iconsax.bag_2;
      case 'PROMOTION':
        return Iconsax.discount_shape;
      default:
        return Iconsax.notification;
    }
  }

  Color _getColorForType(String type) {
    switch (type.toUpperCase()) {
      case 'ORDER_STATUS_CHANGE':
        return AppColors.primary;
      case 'DRIVER_ASSIGNED':
      case 'ORDER_ASSIGNED':
        return Colors.blue;
      case 'NEW_ORDER':
        return Colors.green;
      case 'PROMOTION':
        return Colors.amber.shade700;
      default:
        return AppColors.accentGold;
    }
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    return DateFormat('yyyy/MM/dd HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _getColorForType(notification.type);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notification.isRead
              ? (isDark ? const Color(0xFF1B202E) : Colors.white)
              : (isDark ? const Color(0xFF232A3D) : const Color(0xFFF3F7FA)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notification.isRead
                ? (isDark ? Colors.white10 : Colors.black12)
                : AppColors.primary.withValues(alpha: 0.35),
            width: notification.isRead ? 1 : 1.5,
          ),
          boxShadow: [
            if (!notification.isRead)
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_getIconForType(notification.type), color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: notification.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                            color: isDark ? AppColors.darkText : AppColors.lightText,
                          ),
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notification.message,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: isDark
                          ? AppColors.darkMutedText
                          : AppColors.lightMutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatTime(notification.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.darkMutedText.withValues(alpha: 0.7)
                              : AppColors.lightMutedText.withValues(alpha: 0.7),
                        ),
                      ),
                      if (notification.orderId != null &&
                          notification.orderId!.isNotEmpty)
                        Row(
                          children: const [
                            Text(
                              'عرض الطلب',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(Iconsax.arrow_left_2,
                                size: 12, color: AppColors.primary),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
