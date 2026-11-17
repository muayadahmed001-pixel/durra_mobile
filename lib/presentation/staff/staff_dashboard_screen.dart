import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../data/models/order_model.dart';
import '../../logic/orders/orders_cubit.dart';
import '../../logic/orders/orders_state.dart';
import 'staff_order_detail_screen.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _pollingTimer;
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    context.read<OrdersCubit>().fetchOrders();
    context.read<OrdersCubit>().fetchDrivers();
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) {
        context.read<OrdersCubit>().fetchOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<OrdersCubit, OrdersState>(
      listener: (context, state) {
        if (state.error != null) {
          toastification.show(
            context: context,
            title: Text(state.error!),
            type: ToastificationType.error,
            autoCloseDuration: const Duration(seconds: 3),
            showProgressBar: true,
          );
          context.read<OrdersCubit>().clearError();
        }
      },
      builder: (context, state) {
        final allOrders = state.orders;
        final pendingOrders = allOrders.where((o) => o.status == OrderStatus.pending).toList();
        final preparingOrders = allOrders
            .where((o) => o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing)
            .toList();
        final readyOrders = allOrders
            .where((o) => o.status == OrderStatus.ready || o.status == OrderStatus.assigned)
            .toList();
        final deliveredOrders =
            allOrders.where((o) => o.status == OrderStatus.delivered).toList();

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
                  child: const Icon(Iconsax.task_square, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'تجهيز الطلبات (الموظف)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _soundEnabled ? Iconsax.volume_high : Iconsax.volume_slash,
                  color: _soundEnabled ? AppColors.primary : AppColors.lightMutedText,
                  size: 20,
                ),
                tooltip: _soundEnabled ? 'تعطيل التنبيه الصوتي' : 'تفعيل التنبيه الصوتي',
                onPressed: () {
                  setState(() => _soundEnabled = !_soundEnabled);
                  toastification.show(
                    context: context,
                    title: Text(_soundEnabled ? 'تم تفعيل التنبيه الصوتي' : 'تم كتم التنبيه الصوتي'),
                    type: ToastificationType.info,
                    autoCloseDuration: const Duration(seconds: 2),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Iconsax.refresh, size: 20),
                tooltip: 'تحديث الطلبات',
                onPressed: () => context.read<OrdersCubit>().fetchOrders(),
              ),
              const SizedBox(width: 6),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(104),
              child: Column(
                children: [
                  // KPI Stat Counters
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.horizontalPadding(context),
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        _buildStatChip('جديدة', pendingOrders.length, AppColors.statusPending, isDark),
                        const SizedBox(width: 8),
                        _buildStatChip('تحضير', preparingOrders.length, AppColors.statusPreparing, isDark),
                        const SizedBox(width: 8),
                        _buildStatChip('جاهزة', readyOrders.length, AppColors.statusReady, isDark),
                        const SizedBox(width: 8),
                        _buildStatChip('مكتملة', deliveredOrders.length, AppColors.statusDelivered, isDark),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    indicatorColor: AppColors.primary,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.lightMutedText,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    tabs: [
                      Tab(text: 'الكل (${allOrders.length})'),
                      Tab(text: 'جديد (${pendingOrders.length})'),
                      Tab(text: 'تحضير (${preparingOrders.length})'),
                      Tab(text: 'جاهز (${readyOrders.length})'),
                      Tab(text: 'مكتمل (${deliveredOrders.length})'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildStaffOrdersList(allOrders, isDark),
              _buildStaffOrdersList(pendingOrders, isDark),
              _buildStaffOrdersList(preparingOrders, isDark),
              _buildStaffOrdersList(readyOrders, isDark),
              _buildStaffOrdersList(deliveredOrders, isDark),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatChip(String title, int count, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffOrdersList(List<OrderModel> orders, bool isDark) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [AppColors.cardShadow],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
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
              const SizedBox(height: 14),
              const Text(
                'لا توجد طلبات في هذا القسم حالياً',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              const Text(
                'الطلبات الجديدة ستظهر هنا تلقائياً فور تأكيدها من العملاء.',
                style: TextStyle(fontSize: 12, color: AppColors.lightMutedText),
              ),
            ],
          ),
        ),
      );
    }

    final isDesktopOrTablet = !Responsive.isMobile(context);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<OrdersCubit>().fetchOrders(),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
          child: isDesktopOrTablet
              ? GridView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.horizontalPadding(context),
                    vertical: 16,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.8,
                  ),
                  itemCount: orders.length,
                  itemBuilder: (context, index) => _buildStaffOrderCard(orders[index], isDark),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) => _buildStaffOrderCard(orders[index], isDark),
                ),
        ),
      ),
    );
  }

  Widget _buildStaffOrderCard(OrderModel order, bool isDark) {
    final formattedTime = DateFormat('hh:mm a', 'ar').format(order.createdAt);
    final updating = context.watch<OrdersCubit>().state.updatingOrderId == order.id;

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => StaffOrderDetailScreen(order: order)),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [AppColors.cardShadow],
          border: Border.all(
            color: order.status == OrderStatus.pending
                ? AppColors.warning
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: order.status == OrderStatus.pending ? 1.5 : 1.0,
          ),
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
                      child: const Icon(Iconsax.receipt, size: 16, color: AppColors.primary),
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
            const SizedBox(height: 10),

            // Customer Name & Abhar address
            Row(
              children: [
                const Icon(Iconsax.user, size: 15, color: AppColors.lightMutedText),
                const SizedBox(width: 6),
                Text(
                  order.customerName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const Spacer(),
                const Icon(Iconsax.clock, size: 13, color: AppColors.lightMutedText),
                const SizedBox(width: 4),
                Text(
                  formattedTime,
                  style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Iconsax.location, size: 15, color: AppColors.primary),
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
            const Divider(height: 16),

            // Items Preview
            Text(
              '${order.items.length} أصناف: ${order.items.map((i) => '${i.quantity}x ${i.productName}').join('، ')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 10),

            // Quick Status Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${order.total.toStringAsFixed(2)} ر.س',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.primaryDark : AppColors.primary,
                  ),
                ),
                if (order.status == OrderStatus.pending) ...[
                  ElevatedButton.icon(
                    onPressed: updating ? null : () => _showConfirmOrderDialog(context, order),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    icon: updating
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded, size: 16),
                    label: const Text('تأكيد الطلب', style: TextStyle(fontSize: 12)),
                  ),
                ] else if (order.status == OrderStatus.confirmed) ...[
                  ElevatedButton(
                    onPressed: updating
                        ? null
                        : () {
                            context.read<OrdersCubit>().updateOrderStatus(
                                  orderId: order.id,
                                  status: 'PREPARING',
                                );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusPreparing,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.soup_kitchen_rounded, size: 14),
                        SizedBox(width: 4),
                        Text('بدء التجهيز', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ] else if (order.status == OrderStatus.preparing) ...[
                  ElevatedButton(
                    onPressed: updating
                        ? null
                        : () {
                            context.read<OrdersCubit>().updateOrderStatus(
                                  orderId: order.id,
                                  status: 'READY',
                                );
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.statusReady,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inventory_2_rounded, size: 14),
                        SizedBox(width: 4),
                        Text('اكتمل التجهيز', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ] else if (order.status == OrderStatus.ready) ...[
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => StaffOrderDetailScreen(order: order)),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                      side: const BorderSide(color: AppColors.primary),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.two_wheeler_rounded, size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text('إسناد سائق', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                      ],
                    ),
                  ),
                ] else ...[
                  const Text('تم التسليم للعميل بنجاح',
                      style: TextStyle(fontSize: 11, color: AppColors.statusDelivered, fontWeight: FontWeight.bold)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmOrderDialog(BuildContext context, OrderModel order) {
    final feeController = TextEditingController(
      text: order.deliveryFee > 0 ? order.deliveryFee.toStringAsFixed(0) : '',
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final enteredFee = double.tryParse(feeController.text.trim()) ?? 0.0;
            final calculatedTotal = order.subtotal + enteredFee - order.discount;

            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkCard : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'تأكيد الطلب وتحديد رسوم التوصيل',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Order and customer brief
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person_outline_rounded, size: 15, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${order.customerName} (${order.customerPhone})',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 15, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  order.deliveryAddress,
                                  style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('مجموع المنتجات:', style: TextStyle(fontSize: 12)),
                              Text(
                                '${order.subtotal.toStringAsFixed(2)} ر.س',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Delivery fee input
                    const Text(
                      'رسوم التوصيل لهذا الطلب (ر.س):',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: feeController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        hintText: 'أدخل رسوم التوصيل (مثال: 15)',
                        prefixIcon: const Icon(Icons.delivery_dining_rounded, color: AppColors.primary),
                        suffixText: 'ر.س',
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E2A22) : const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Quick fee suggestion chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [0.0, 10.0, 15.0, 20.0, 25.0].map((quickFee) {
                        final isSelected = (feeController.text.trim() == quickFee.toStringAsFixed(0));
                        return ChoiceChip(
                          label: Text(quickFee == 0 ? 'مجاني (0)' : '${quickFee.toStringAsFixed(0)} ر.س'),
                          selected: isSelected,
                          onSelected: (_) {
                            feeController.text = quickFee.toStringAsFixed(0);
                            setDialogState(() {});
                          },
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : (isDark ? AppColors.darkText : AppColors.lightText),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Updated total preview
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الإجمالي الجديد للطلب:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(
                            '${calculatedTotal.toStringAsFixed(2)} ر.س',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    final fee = double.tryParse(feeController.text.trim()) ?? 0.0;
                    Navigator.of(dialogCtx).pop();
                    context.read<OrdersCubit>().updateOrderStatus(
                          orderId: order.id,
                          status: 'CONFIRMED',
                          deliveryFee: fee,
                        );
                  },
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('تأكيد الطلب والرسوم'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
