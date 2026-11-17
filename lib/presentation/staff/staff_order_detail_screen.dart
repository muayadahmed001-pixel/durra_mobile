import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/order_model.dart';
import '../../data/models/user_model.dart';
import '../../logic/orders/orders_cubit.dart';
import '../../logic/orders/orders_state.dart';

class StaffOrderDetailScreen extends StatefulWidget {
  final OrderModel order;

  const StaffOrderDetailScreen({super.key, required this.order});

  @override
  State<StaffOrderDetailScreen> createState() => _StaffOrderDetailScreenState();
}

class _StaffOrderDetailScreenState extends State<StaffOrderDetailScreen> {
  late final Set<String> _checkedItemIds;
  UserModel? _selectedDriver;
  Timer? _liveTrackingTimer;
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _checkedItemIds = <String>{};
    _mapController = MapController();
    _loadCheckedItems();
    context.read<OrdersCubit>().fetchDrivers();

    // Auto-poll live driver coordinates & status every 8 seconds
    _liveTrackingTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) {
        context.read<OrdersCubit>().fetchOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _liveTrackingTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadCheckedItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('staff_checklist_${widget.order.id}');
      if (list != null && mounted) {
        setState(() {
          _checkedItemIds.addAll(list);
        });
      }
    } catch (_) {}
  }

  Future<void> _saveCheckedItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('staff_checklist_${widget.order.id}', _checkedItemIds.toList());
    } catch (_) {}
  }

  Future<void> _openGoogleMapsNavigation({required double lat, required double lng}) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('الإحداثيات: $lat, $lng')),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _openDriverNavigation({
    required double driverLat,
    required double driverLng,
    required double destLat,
    required double destLng,
  }) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&origin=$driverLat,$driverLng&destination=$destLat,$destLng');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  Future<void> _makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تعذر فتح تطبيق الهاتف للرقم: $cleanPhone')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('رقم الهاتف: $cleanPhone')),
        );
      }
    }
  }

  void _copyOrderSummary(OrderModel order) {
    final buffer = StringBuffer();
    buffer.writeln('طلب #${order.orderNumber} - أسواق ومخابز درة أبحر');
    buffer.writeln('العميل: ${order.customerName} (${order.customerPhone})');
    buffer.writeln('العنوان: ${order.deliveryAddress}');
    if (order.notes != null && order.notes!.isNotEmpty) {
      buffer.writeln('ملاحظات: ${order.notes}');
    }
    buffer.writeln('--- الأصناف (${order.items.length}) ---');
    for (final item in order.items) {
      buffer.writeln('• ${item.productName} × ${item.quantity} = ${item.total.toStringAsFixed(2)} ر.س');
    }
    buffer.writeln('--------------------');
    buffer.writeln('الإجمالي: ${order.total.toStringAsFixed(2)} ر.س (${order.paymentMethod == 'CASH' ? 'كاش' : 'دفع إلكتروني'})');
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ ملخص الطلب بنجاح لمشاركته مع المستودع أو السائق'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _showCancelDialog(BuildContext context, OrderModel order) {
    final controller = TextEditingController(text: 'تم الإلغاء بناء على رغبة العميل');
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('هل أنت متأكد من إلغاء هذا الطلب؟'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'سبب الإلغاء',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('رجوع'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () {
              Navigator.of(dCtx).pop();
              context.read<OrdersCubit>().updateOrderStatus(
                    orderId: order.id,
                    status: 'CANCELLED',
                  );
            },
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<OrdersCubit, OrdersState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: AppColors.destructive),
          );
          context.read<OrdersCubit>().clearError();
        }
      },
      builder: (context, state) {
        // Find current order in state or fallback to widget.order
        final currentOrder = state.orders.where((o) => o.id == widget.order.id).firstOrNull ?? widget.order;
        final drivers = state.drivers;
        final isUpdating = state.updatingOrderId == currentOrder.id;
        final formattedDate = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(currentOrder.createdAt);

        return Scaffold(
          appBar: AppBar(
            title: Text('طلب #${currentOrder.orderNumber}'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.copy_all_rounded, size: 20),
                tooltip: 'نسخ ملخص الطلب للتجهيز',
                onPressed: () => _copyOrderSummary(currentOrder),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Order Header Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [AppColors.cardShadow],
                      border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الحالة الحالية',
                              style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currentOrder.status.arabicLabel,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: currentOrder.status.color,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: currentOrder.status.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: currentOrder.status.color.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            formattedDate,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Customer Contact Card
                  _buildSectionContainer(
                    title: 'بيانات العميل',
                    icon: Icons.person_rounded,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentOrder.customerName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                Text(
                                  currentOrder.customerPhone,
                                  style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _makePhoneCall(currentOrder.customerPhone),
                              icon: const Icon(Icons.phone_rounded, size: 16),
                              label: const Text('اتصال'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                minimumSize: Size.zero,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.location_on_rounded, size: 16, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                currentOrder.deliveryAddress,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        if (currentOrder.notes != null && currentOrder.notes!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFEFF3F0),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.note_alt_outlined, size: 16, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'ملاحظات: ${currentOrder.notes}',
                                    style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Customer & Driver Live Map Tracking
                  _buildCustomerAndDriverMapCard(currentOrder, isDark),
                  const SizedBox(height: 16),

                  // Packing Items Checklist
                  _buildSectionContainer(
                    title: 'قائمة التجهيز والتغليف (${_checkedItemIds.length}/${currentOrder.items.length})',
                    icon: Icons.checklist_rounded,
                    isDark: isDark,
                    action: InkWell(
                      onTap: () {
                        setState(() {
                          if (_checkedItemIds.length == currentOrder.items.length) {
                            _checkedItemIds.clear();
                          } else {
                            _checkedItemIds.addAll(currentOrder.items.map((i) => i.id));
                          }
                        });
                        _saveCheckedItems();
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _checkedItemIds.length == currentOrder.items.length ? 'إلغاء التحديد' : 'تحديد الكل',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        // Progress Bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: currentOrder.items.isNotEmpty
                                ? _checkedItemIds.length / currentOrder.items.length
                                : 0.0,
                            backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            color: AppColors.primary,
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Item rows
                        ...currentOrder.items.map((item) {
                          final isChecked = _checkedItemIds.contains(item.id);

                          return InkWell(
                            onTap: () {
                              setState(() {
                                if (isChecked) {
                                  _checkedItemIds.remove(item.id);
                                } else {
                                  _checkedItemIds.add(item.id);
                                }
                              });
                              _saveCheckedItems();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: isChecked
                                    ? (isDark ? const Color(0xFF1B2E23) : const Color(0xFFE8F5EE))
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isChecked ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                    color: isChecked ? AppColors.primary : AppColors.lightMutedText,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF274134) : const Color(0xFFE3EBE5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${item.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.productName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        decoration: isChecked ? TextDecoration.lineThrough : null,
                                        color: isChecked
                                          ? AppColors.lightMutedText
                                          : (isDark ? AppColors.darkText : AppColors.lightText),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${item.total.toStringAsFixed(2)} ر.س',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Order Financial Breakdown & Delivery Fee Card
                  _buildSectionContainer(
                    title: 'الحساب ورسوم التوصيل',
                    icon: Icons.receipt_long_rounded,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('مجموع المنتجات:', style: TextStyle(fontSize: 13)),
                            Text(
                              '${currentOrder.subtotal.toStringAsFixed(2)} ر.س',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.delivery_dining_rounded, size: 16, color: AppColors.primary),
                                SizedBox(width: 4),
                                Text('رسوم التوصيل:', style: TextStyle(fontSize: 13)),
                              ],
                            ),
                            Row(
                              children: [
                                Text(
                                  currentOrder.deliveryFee > 0
                                      ? '${currentOrder.deliveryFee.toStringAsFixed(2)} ر.س'
                                      : '0.00 ر.س (مجاني)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: currentOrder.deliveryFee > 0 ? AppColors.primary : const Color(0xFF059669),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => _showEditFeeDialog(context, currentOrder),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'تعديل',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (currentOrder.discount > 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('خصم الكوبون:', style: TextStyle(fontSize: 13)),
                              Text(
                                '- ${currentOrder.discount.toStringAsFixed(2)} ر.س',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green),
                              ),
                            ],
                          ),
                        ],
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('الإجمالي الكلي للطلب:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            Text(
                              '${currentOrder.total.toStringAsFixed(2)} ر.س',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Driver Assignment Card
                  _buildSectionContainer(
                    title: 'إسناد السائق',
                    icon: Icons.delivery_dining_rounded,
                    isDark: isDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (currentOrder.driver != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'السائق الحالي: ${currentOrder.driver!.name}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Driver Picker Dropdown
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1B2E23) : const Color(0xFFF0F4F1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<UserModel>(
                              value: _selectedDriver,
                              hint: const Text('اختر سائقًا للإسناد', style: TextStyle(fontSize: 13)),
                              isExpanded: true,
                              items: drivers.map((driver) {
                                return DropdownMenuItem<UserModel>(
                                  value: driver,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(driver.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      Text(
                                        driver.vehicleType ?? 'سائق نشط',
                                        style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => _selectedDriver = val),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: (_selectedDriver == null || isUpdating)
                              ? null
                              : () {
                                  context.read<OrdersCubit>().updateOrderStatus(
                                        orderId: currentOrder.id,
                                        status: 'ASSIGNED',
                                        driverId: _selectedDriver!.id,
                                      );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('تم إسناد الطلب للسائق: ${_selectedDriver!.name}'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                          label: const Text('تأكيد إسناد السائق'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Status Transition Actions
                  const Text('تغيير حالة الطلب', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (currentOrder.status == OrderStatus.pending)
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isUpdating
                                ? null
                                : () => _showConfirmOrderDialog(context, currentOrder),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('تأكيد الطلب وتحديد الرسوم'),
                          ),
                        ),
                      if (currentOrder.status == OrderStatus.confirmed)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isUpdating
                                ? null
                                : () => context.read<OrdersCubit>().updateOrderStatus(
                                      orderId: currentOrder.id,
                                      status: 'PREPARING',
                                    ),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)),
                            child: const Text('بدء التجهيز'),
                          ),
                        ),
                      if (currentOrder.status == OrderStatus.preparing)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isUpdating
                                ? null
                                : () => context.read<OrdersCubit>().updateOrderStatus(
                                      orderId: currentOrder.id,
                                      status: 'READY',
                                    ),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6)),
                            child: const Text('اكتمل التجهيز وهو جاهز للتوصيل'),
                          ),
                        ),
                      if (currentOrder.status == OrderStatus.ready && currentOrder.driver != null)
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isUpdating
                                ? null
                                : () => context.read<OrdersCubit>().updateOrderStatus(
                                      orderId: currentOrder.id,
                                      status: 'PICKED_UP',
                                    ),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                            child: const Text('تم استلام السائق للطلب'),
                          ),
                        ),
                    ],
                  ),
                  if (currentOrder.status != OrderStatus.delivered &&
                      currentOrder.status != OrderStatus.cancelled) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: isUpdating ? null : () => _showCancelDialog(context, currentOrder),
                      icon: const Icon(Icons.cancel_outlined, size: 18, color: Color(0xFFDC2626)),
                      label: const Text('إلغاء هذا الطلب', style: TextStyle(color: Color(0xFFDC2626))),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionContainer({
    required String title,
    required IconData icon,
    required Widget child,
    required bool isDark,
    Widget? action,
  }) {
    return Container(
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
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              if (action != null) action,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildCustomerAndDriverMapCard(OrderModel currentOrder, bool isDark) {
    final customerLat = currentOrder.deliveryLatitude ?? 21.7588;
    final customerLng = currentOrder.deliveryLongitude ?? 39.1245;
    final hasRealCustomerCoords = currentOrder.deliveryLatitude != null && currentOrder.deliveryLongitude != null;
    final customerPoint = LatLng(customerLat, customerLng);
    const storePoint = LatLng(21.7645, 39.1234);

    final driver = currentOrder.driver;
    final hasDriverCoords = driver?.currentLatitude != null && driver?.currentLongitude != null;
    final driverPoint = hasDriverCoords
        ? LatLng(driver!.currentLatitude!, driver.currentLongitude!)
        : null;

    final markers = <Marker>[
      // Store Marker (Durra Abhar)
      Marker(
        point: storePoint,
        width: 65,
        height: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF047857),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: const Text(
                'درة أبحر',
                style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            const Icon(Icons.storefront_rounded, color: Color(0xFF047857), size: 28),
          ],
        ),
      ),

      // Customer Marker
      Marker(
        point: customerPoint,
        width: 80,
        height: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
              child: const Text(
                'موقع العميل',
                style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            const Icon(Icons.location_on_rounded, color: Color(0xFFDC2626), size: 34),
          ],
        ),
      ),

      // Driver Live Marker (if available)
      if (driverPoint != null)
        Marker(
          point: driverPoint,
          width: 90,
          height: 66,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                ),
                child: Text(
                  'السائق: ${driver!.name.split(' ').first}',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 6)],
                ),
                child: const Icon(Icons.delivery_dining_rounded, color: Colors.white, size: 20),
              ),
            ],
          ),
        ),
    ];

    return _buildSectionContainer(
      title: 'خريطة التوصيل وتتبع السائق',
      icon: Icons.map_rounded,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live Status Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: hasDriverCoords
                  ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF))
                  : (isDark ? const Color(0xFF1E2D24) : const Color(0xFFF0FDF4)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasDriverCoords ? const Color(0xFF93C5FD) : const Color(0xFF86EFAC),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasDriverCoords ? Icons.radar_rounded : Icons.location_pin,
                  color: hasDriverCoords ? const Color(0xFF2563EB) : const Color(0xFF16A34A),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasDriverCoords
                        ? 'تتبع لحظي لموقع السائق (${driver!.name}) وموقع العميل'
                        : hasRealCustomerCoords
                            ? 'تم تثبيت موقع العميل بدقة على الخريطة'
                            : 'موقع العميل التقديري في أبحر (انظر العنوان المدون)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: hasDriverCoords ? const Color(0xFF2563EB) : const Color(0xFF15803D),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Real Interactive Map Box
          Container(
            height: 220,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: driverPoint ?? customerPoint,
                      initialZoom: driverPoint != null ? 14.0 : 15.0,
                      minZoom: 10.0,
                      maxZoom: 18.5,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                        userAgentPackageName: 'com.durraabhar.app',
                        maxZoom: 19,
                        fallbackUrl: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c'],
                      ),
                      MarkerLayer(markers: markers),
                    ],
                  ),

                  // Map Zoom In/Out & Center Controls
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Material(
                          color: isDark ? const Color(0xFF1E2838) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          elevation: 2,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              final newZoom = (_mapController.camera.zoom + 1).clamp(10.0, 19.0);
                              _mapController.move(_mapController.camera.center, newZoom);
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Material(
                          color: isDark ? const Color(0xFF1E2838) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          elevation: 2,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              final newZoom = (_mapController.camera.zoom - 1).clamp(10.0, 19.0);
                              _mapController.move(_mapController.camera.center, newZoom);
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.remove_rounded, size: 18, color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Material(
                          color: isDark ? const Color(0xFF1E2838) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          elevation: 2,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              _mapController.move(customerPoint, 15.5);
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.my_location_rounded, size: 18, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Action Buttons: Open in Google Maps
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openGoogleMapsNavigation(lat: customerLat, lng: customerLng),
                  icon: const Icon(Icons.navigation_rounded, size: 16),
                  label: const Text('ملاحة لموقع العميل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (hasDriverCoords) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openDriverNavigation(
                      driverLat: driver!.currentLatitude!,
                      driverLng: driver.currentLongitude!,
                      destLat: customerLat,
                      destLng: customerLng,
                    ),
                    icon: const Icon(Icons.route_rounded, size: 16),
                    label: const Text('مسار السائق المباشر', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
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
                    Text(
                      'العميل: ${order.customerName}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'العنوان: ${order.deliveryAddress}',
                      style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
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
                    const SizedBox(height: 14),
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

  void _showEditFeeDialog(BuildContext context, OrderModel order) {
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
              title: const Row(
                children: [
                  Icon(Icons.delivery_dining_rounded, color: AppColors.primary, size: 22),
                  SizedBox(width: 10),
                  Text('تعديل رسوم التوصيل', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'تعديل رسوم التوصيل للطلب #${order.orderNumber}',
                      style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: feeController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: 'رسوم التوصيل (ر.س)',
                        hintText: '0.00',
                        prefixIcon: const Icon(Icons.delivery_dining_rounded, color: AppColors.primary),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E2A22) : const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('الإجمالي الجديد:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(
                          '${calculatedTotal.toStringAsFixed(2)} ر.س',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final fee = double.tryParse(feeController.text.trim()) ?? 0.0;
                    Navigator.of(dialogCtx).pop();
                    context.read<OrdersCubit>().updateOrderStatus(
                          orderId: order.id,
                          status: order.status.name.toUpperCase(),
                          deliveryFee: fee,
                        );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('حفظ الرسوم'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
