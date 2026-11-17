import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/models/order_model.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/driver/driver_cubit.dart';
import '../../logic/driver/driver_state.dart';
import 'driver_delivery_screen.dart';
import 'driver_history_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    context.read<DriverCubit>().fetchOrders();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        context.read<DriverCubit>().fetchOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final horizontalPad = Responsive.horizontalPadding(context);

    return BlocConsumer<DriverCubit, DriverState>(
      listener: (context, state) {
        if (state.error != null) {
          toastification.show(
            context: context,
            title: Text(state.error!),
            type: ToastificationType.error,
            autoCloseDuration: const Duration(seconds: 3),
            showProgressBar: true,
          );
          context.read<DriverCubit>().clearError();
        }
      },
      builder: (context, state) {
        final activeOrders = state.activeOrders;
        final completedOrders = state.completedOrders;
        final cashCollected = state.totalCashCollected;
        final isAvailable = state.isAvailable;

        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Iconsax.truck_fast, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Text('لوحة السائق والتوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Iconsax.clock, size: 20),
                tooltip: 'سجل التوصيل',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DriverHistoryScreen()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Iconsax.refresh, size: 20),
                tooltip: 'تحديث',
                onPressed: () => context.read<DriverCubit>().fetchOrders(),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => context.read<DriverCubit>().fetchOrders(),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Availability Switch Banner
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, authState) {
                            final driverId = authState is Authenticated ? authState.user.id : '';

                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isAvailable
                                    ? (isDark ? const Color(0xFF132A20) : const Color(0xFFE8F8F0))
                                    : (isDark ? const Color(0xFF2E1919) : const Color(0xFFFDE8E8)),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isAvailable ? AppColors.success : AppColors.destructive,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isAvailable ? AppColors.success : AppColors.destructive,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isAvailable ? 'أنت متصل ومتاح للتوصيل' : 'أنت غير متاح حالياً',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: isAvailable ? AppColors.success : AppColors.destructive,
                                            ),
                                          ),
                                          Text(
                                            isAvailable
                                                ? 'يتم إسناد طلبات أحياء أبحر الجديدة إليك'
                                                : 'لن يتم إسناد طلبات جديدة لحسابك',
                                            style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Switch(
                                    value: isAvailable,
                                    activeThumbColor: AppColors.success,
                                    onChanged: (val) {
                                      context.read<DriverCubit>().toggleAvailability(driverId, val);
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Driver KPI Counters
                        Row(
                          children: [
                            _buildStatBox(
                              title: 'قيد التوصيل',
                              value: '${activeOrders.length}',
                              icon: Iconsax.truck_fast,
                              color: AppColors.primary,
                              isDark: isDark,
                            ),
                            const SizedBox(width: 8),
                            _buildStatBox(
                              title: 'مسلّمة اليوم',
                              value: '${completedOrders.length}',
                              icon: Iconsax.tick_circle,
                              color: AppColors.success,
                              isDark: isDark,
                            ),
                            const SizedBox(width: 8),
                            _buildStatBox(
                              title: 'كاش محصّل',
                              value: '${cashCollected.toStringAsFixed(0)} ر.س',
                              icon: Iconsax.wallet_3,
                              color: AppColors.warning,
                              isDark: isDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Section Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Iconsax.task, size: 20, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  'الطلبات المسندة إليك (${activeOrders.length})',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                              ],
                            ),
                            if (activeOrders.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'نشط الآن',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Active Orders List
                        if (activeOrders.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCard : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: const [AppColors.cardShadow],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Image.asset(
                                      'assets/images/empty_orders.jpg',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Icon(
                                        Iconsax.box_remove,
                                        size: 48,
                                        color: AppColors.lightMutedText.withValues(alpha: 0.4),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'لا توجد طلبات مسندة إليك حالياً',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'ابقَ متصلاً لاستقبال طلبات التوصيل فور تجهيزها في المتجر.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                                ),
                              ],
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: activeOrders.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return _buildDriverOrderCard(activeOrders[index], isDark);
                            },
                          ),

                        // Completed Deliveries Section
                        if (completedOrders.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Iconsax.tick_circle, size: 20, color: AppColors.success),
                                  const SizedBox(width: 8),
                                  Text(
                                    'الطلبات المكتملة والمستلمة (${completedOrders.length})',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const DriverHistoryScreen()),
                                  );
                                },
                                child: const Text('عرض السجل الكامل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: completedOrders.take(10).length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              return _buildDriverOrderCard(completedOrders[index], isDark);
                            },
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatBox({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.lightMutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverOrderCard(OrderModel order, bool isDark) {
    final formattedTime = DateFormat('hh:mm a', 'ar').format(order.createdAt);
    final updating = context.watch<DriverCubit>().state.updatingOrderId == order.id;

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DriverDeliveryScreen(order: order)),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [AppColors.cardShadow],
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Iconsax.truck_fast, size: 16, color: AppColors.primary),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      order.orderNumber,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: order.status.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    order.status.arabicLabel,
                    style: TextStyle(
                      color: order.status.color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Customer Name & Abhar Address
            Row(
              children: [
                const Icon(Iconsax.user, size: 16, color: AppColors.lightMutedText),
                const SizedBox(width: 6),
                Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const Spacer(),
                Text(formattedTime, style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Iconsax.location, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.deliveryAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                  ),
                ),
              ],
            ),

            // Cash collection badge
            if (order.paymentMethod == 'CASH') ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Iconsax.money_recive, color: AppColors.warning, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'تحصيل نقدًا عند التسليم: ${order.total.toStringAsFixed(2)} ر.س',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 20),

            // Stepper Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${order.items.length} أصناف • ${order.total.toStringAsFixed(2)} ر.س',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                if (order.status == OrderStatus.assigned)
                  ElevatedButton(
                    onPressed: updating
                        ? null
                        : () {
                            context.read<DriverCubit>().updateStatus(order.id, OrderStatus.pickedUp);
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: updating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inventory_2_rounded, size: 14),
                              SizedBox(width: 4),
                              Text('استلام من المتجر', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                  )
                else if (order.status == OrderStatus.pickedUp)
                  ElevatedButton(
                    onPressed: updating
                        ? null
                        : () {
                            context.read<DriverCubit>().updateStatus(order.id, OrderStatus.onTheWay);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusPreparing,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_car_rounded, size: 14),
                        SizedBox(width: 4),
                        Text('الانطلاق للعميل', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  )
                else if (order.status == OrderStatus.onTheWay)
                  ElevatedButton(
                    onPressed: updating
                        ? null
                        : () {
                            context.read<DriverCubit>().updateStatus(order.id, OrderStatus.delivered);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Text('تم التوصيل ✅', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
