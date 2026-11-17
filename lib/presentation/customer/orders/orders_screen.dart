import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product_model.dart';
import '../../../logic/cart/cart_cubit.dart';
import '../../../logic/checkout/checkout_cubit.dart';
import '../../../logic/orders/orders_cubit.dart';
import '../../../logic/orders/orders_state.dart';
import '../checkout/checkout_screen.dart';
import 'customer_order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<OrdersCubit>().fetchOrders();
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

  Future<void> _makePhoneCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Future<void> _openDriverLocation(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();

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
              child: const Icon(Iconsax.receipt_1, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('طلباتي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Iconsax.refresh, size: 20),
            tooltip: 'تحديث الطلبات',
            onPressed: () => context.read<OrdersCubit>().fetchOrders(),
          ),
          const SizedBox(width: 6),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.lightMutedText,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(text: 'الطلبات الجارية'),
            Tab(text: 'الطلبات المكتملة'),
          ],
        ),
      ),
      body: BlocConsumer<OrdersCubit, OrdersState>(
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
          if (state.isLoading && state.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final activeOrders = state.activeOrders;
          final pastOrders = state.pastOrders;

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrdersList(activeOrders, isActiveTab: true, isDark: isDark),
              _buildOrdersList(pastOrders, isActiveTab: false, isDark: isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrdersList(List<OrderModel> orders, {required bool isActiveTab, required bool isDark}) {
    final horizontalPad = Responsive.horizontalPadding(context);

    if (orders.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => context.read<OrdersCubit>().fetchOrders(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [AppColors.cardShadow],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/images/empty_orders.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: isDark ? const Color(0xFF1E2435) : AppColors.lightSecondary,
                      child: Icon(
                        isActiveTab ? Iconsax.shopping_bag : Iconsax.clock,
                        size: 42,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isActiveTab ? 'لا توجد طلبات جارية حالياً' : 'لا يوجد سجل طلبات سابقة',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'استكشف منتجات درة أبحر الطازجة وأطلب الآن بكل سهولة.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.lightMutedText),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<OrdersCubit>().fetchOrders(),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              return _buildOrderCard(orders[index], isDark);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order, bool isDark) {
    final formattedDate = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(order.createdAt);
    final isCancelling = context.watch<OrdersCubit>().state.cancellingOrderId == order.id;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Order number and status badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isDark ? AppColors.darkText : AppColors.lightText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedDate,
                      style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: order.status.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: order.status.color.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    order.status.arabicLabel,
                    style: TextStyle(
                      color: order.status.color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Visual 4-Stage Stepper for Active Orders
            if (order.status.isActive) ...[
              _buildActiveOrderTimeline(order.status, isDark),
              const SizedBox(height: 16),
            ],

            // Driver Card (if assigned)
            if (order.driver != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF162338) : AppColors.lightSecondary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Iconsax.truck_fast, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'السائق: ${order.driver!.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          if (order.driver!.vehicleType != null)
                            Text(
                              '${order.driver!.vehicleType} • ${order.driver!.vehiclePlate ?? ''}',
                              style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                            ),
                        ],
                      ),
                    ),
                    if (order.driver!.currentLatitude != null &&
                        order.driver!.currentLongitude != null &&
                        order.status == OrderStatus.onTheWay)
                      IconButton(
                        icon: const Icon(Iconsax.map_1, color: AppColors.primary, size: 20),
                        tooltip: 'موقع السائق المباشر',
                        onPressed: () => _openDriverLocation(
                          order.driver!.currentLatitude!,
                          order.driver!.currentLongitude!,
                        ),
                      ),
                    if (order.driver!.phone != null)
                      IconButton(
                        icon: const Icon(Iconsax.call, color: AppColors.primary, size: 20),
                        tooltip: 'اتصال بالسائق',
                        onPressed: () => _makePhoneCall(order.driver!.phone!),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Delivery Address
            Row(
              children: [
                const Icon(Iconsax.location, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.deliveryAddress,
                    style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // Items Summary
            Column(
              children: order.items.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item.quantity}x ${item.productName}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                      Text(
                        '${item.total.toStringAsFixed(2)} ر.س',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const Divider(height: 20),

            // Delivery Fee Breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('رسوم التوصيل:', style: TextStyle(fontSize: 12, color: AppColors.lightMutedText)),
                Text(
                  order.deliveryFee > 0
                      ? '${order.deliveryFee.toStringAsFixed(2)} ر.س'
                      : (order.subtotal >= 100 ? 'توصيل مجاني' : (order.status == OrderStatus.pending ? 'يحددها المتجر لاحقاً' : 'توصيل مجاني')),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: (order.deliveryFee > 0 || order.subtotal >= 100) ? Colors.green : (isDark ? Colors.white70 : AppColors.lightText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Totals
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('المبلغ الإجمالي:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(
                  '${order.total.toStringAsFixed(2)} ر.س',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.primaryDark : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Cash collection prompt
            if (order.paymentMethod == 'CASH')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.money_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'المبلغ المطلوب دفعه للسائق نقدًا: ${order.total.toStringAsFixed(2)} ر.س',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryDeep),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            // Actions (Cancel or Reorder)
            Row(
              children: [
                if (order.status == OrderStatus.pending) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isCancelling
                          ? null
                          : () => _confirmCancelOrder(context, order.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.destructive,
                        side: const BorderSide(color: AppColors.destructive),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: isCancelling
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.destructive),
                            )
                          : const Text('إلغاء الطلب'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (order.status == OrderStatus.delivered) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRatingBottomSheet(context, order),
                      icon: const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                      label: const Text('تقييم الطلب'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFF59E0B),
                        side: const BorderSide(color: Color(0xFFF59E0B)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      for (final item in order.items) {
                        context.read<CartCubit>().addItem(
                              ProductModel(
                                id: item.productId,
                                name: item.productName,
                                price: item.price,
                                image: item.productImage,
                                categoryId: '',
                              ),
                              quantity: item.quantity,
                            );
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                      );
                    },
                    icon: const Icon(Iconsax.refresh, size: 16),
                    label: const Text('إعادة الطلب'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CustomerOrderDetailScreen(order: order),
                  ),
                );
              },
              icon: const Icon(Icons.location_on_rounded, size: 16),
              label: Text(
                order.status.isActive ? 'عرض تفاصيل الطلب وتتبع السائق لحظياً' : 'عرض تفاصيل الطلب والفاتورة',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: order.status.isActive
                    ? AppColors.primary
                    : (isDark ? const Color(0xFF1E2838) : const Color(0xFFF3F4F6)),
                foregroundColor: order.status.isActive
                    ? Colors.white
                    : (isDark ? AppColors.darkText : AppColors.lightText),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveOrderTimeline(OrderStatus status, bool isDark) {
    const stages = [
      {'label': 'تجهيز', 'icon': Iconsax.box},
      {'label': 'جاهز', 'icon': Iconsax.task_square},
      {'label': 'بالطريق', 'icon': Iconsax.truck_fast},
      {'label': 'وصل', 'icon': Iconsax.tick_circle},
    ];

    final currentStage = status.customerStage;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(stages.length, (index) {
        final isReached = currentStage >= index;
        final isCurrent = currentStage == index;

        return Expanded(
          child: Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isReached
                      ? AppColors.primary
                      : (isDark ? const Color(0xFF1E2435) : const Color(0xFFEFF3F8)),
                ),
                child: Icon(
                  stages[index]['icon'] as IconData,
                  size: 15,
                  color: isReached ? Colors.white : AppColors.lightMutedText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                stages[index]['label'] as String,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isReached ? AppColors.primary : AppColors.lightMutedText,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _confirmCancelOrder(BuildContext context, String orderId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('تأكيد إلغاء الطلب'),
          content: const Text('هل أنت متأكد من رغبتك في إلغاء هذا الطلب؟ لا يمكن التراجع عن هذا الإجراء.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('تراجع'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final success = await context.read<OrdersCubit>().cancelOrder(orderId);
                if (success && context.mounted) {
                  toastification.show(
                    context: context,
                    title: const Text('تم إلغاء الطلب بنجاح'),
                    type: ToastificationType.success,
                    autoCloseDuration: const Duration(seconds: 3),
                    showProgressBar: true,
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
              child: const Text('نعم، إلغاء الطلب'),
            ),
          ],
        );
      },
    );
  }

  void _showRatingBottomSheet(BuildContext context, OrderModel order) {
    int rating = 5;
    final dynamicTags = context.read<CheckoutCubit>().state.settings.ratingTags;
    final selectedTags = <String>{};

    IconData getTagIcon(String tag) {
      if (tag.contains('سريع')) return Icons.flash_on_rounded;
      if (tag.contains('طازج')) return Icons.eco_rounded;
      if (tag.contains('سائق')) return Icons.person_pin_circle_rounded;
      return Icons.inventory_2_rounded;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'تقييم تجربة الطلب #${order.orderNumber}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'رأيك يساعدنا على تحسين سرعة وجودة الخدمة',
                    style: TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      return IconButton(
                        icon: Icon(
                          starValue <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: const Color(0xFFF59E0B),
                          size: 36,
                        ),
                        onPressed: () => setModalState(() => rating = starValue),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: dynamicTags.map((tag) {
                      final isSelected = selectedTags.contains(tag);
                      final icon = getTagIcon(tag);
                      return FilterChip(
                        avatar: Icon(
                          icon,
                          size: 16,
                          color: isSelected ? AppColors.primary : AppColors.lightMutedText,
                        ),
                        label: Text(tag, style: const TextStyle(fontSize: 12)),
                        selected: isSelected,
                        selectedColor: AppColors.primary.withValues(alpha: 0.15),
                        checkmarkColor: AppColors.primary,
                        onSelected: (selected) {
                          setModalState(() {
                            if (selected) {
                              selectedTags.add(tag);
                            } else {
                              selectedTags.remove(tag);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(bContext).pop();
                      toastification.show(
                        context: context,
                        title: const Text('شكراً لتقييمك! نسعد دائماً بخدمتك'),
                        type: ToastificationType.success,
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('إرسال التقييم', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
