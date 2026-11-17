import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/order_model.dart';
import '../../../logic/orders/orders_cubit.dart';
import '../../../logic/orders/orders_state.dart';

/// Real-time Customer Order Tracking & Details Screen
/// Displays moment-by-moment driver GPS updates, interactive map, and order details.
class CustomerOrderDetailScreen extends StatefulWidget {
  final OrderModel order;

  const CustomerOrderDetailScreen({super.key, required this.order});

  @override
  State<CustomerOrderDetailScreen> createState() => _CustomerOrderDetailScreenState();
}

class _CustomerOrderDetailScreenState extends State<CustomerOrderDetailScreen> with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  Timer? _liveTrackingTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();

    // Pulse animation for the live driver marker
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Initial fetch to get latest status & coordinates
    context.read<OrdersCubit>().fetchOrders(silent: true);

    // Live polling every 4 seconds for real-time driver movement
    _liveTrackingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        context.read<OrdersCubit>().fetchOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _liveTrackingTimer?.cancel();
    _pulseController.dispose();
    _mapController.dispose();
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

  Future<void> _openGoogleMaps({required double lat, required double lng}) async {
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

    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) {
        // Resolve latest order state or fallback to widget.order
        final currentOrder = state.orders.where((o) => o.id == widget.order.id).firstOrNull ?? widget.order;
        final formattedDate = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(currentOrder.createdAt);

        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
          appBar: AppBar(
            title: Text('طلب #${currentOrder.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Iconsax.refresh, size: 20),
                tooltip: 'تحديث الموقع والحالة',
                onPressed: () => context.read<OrdersCubit>().fetchOrders(),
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
                  // ── Live Order Status Bar ──
                  _buildHeaderCard(currentOrder, formattedDate, isDark),
                  const SizedBox(height: 16),

                  // ── Stepper / Progress Timeline ──
                  if (currentOrder.status.isActive) ...[
                    _buildStepperCard(currentOrder.status, isDark),
                    const SizedBox(height: 16),
                  ],

                  // ── Real-time Interactive Map with Driver Live Pin ──
                  _buildLiveMapCard(currentOrder, isDark),
                  const SizedBox(height: 16),

                  // ── Driver Info Card (if assigned) ──
                  if (currentOrder.driver != null) ...[
                    _buildDriverCard(currentOrder, isDark),
                    const SizedBox(height: 16),
                  ],

                  // ── Delivery Address Card ──
                  _buildDeliveryAddressCard(currentOrder, isDark),
                  const SizedBox(height: 16),

                  // ── Items Breakdown Card ──
                  _buildItemsCard(currentOrder, isDark),
                  const SizedBox(height: 16),

                  // ── Financial Summary Card ──
                  _buildSummaryCard(currentOrder, isDark),
                  const SizedBox(height: 20),

                  // ── Cancel Order Button (if Pending) ──
                  if (currentOrder.status == OrderStatus.pending) ...[
                    OutlinedButton.icon(
                      onPressed: () => _confirmCancel(context, currentOrder),
                      icon: const Icon(Icons.cancel_outlined, color: AppColors.destructive, size: 18),
                      label: const Text('إلغاء الطلب', style: TextStyle(color: AppColors.destructive, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.destructive),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Header Card ────────────────────────────────────────────────────────────
  Widget _buildHeaderCard(OrderModel order, String formattedDate, bool isDark) {
    return Container(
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
                'حالة الطلب',
                style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
              ),
              const SizedBox(height: 2),
              Text(
                order.status.arabicLabel,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: order.status.color,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: order.status.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: order.status.color.withValues(alpha: 0.3)),
            ),
            child: Text(
              formattedDate,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stepper Card ───────────────────────────────────────────────────────────
  Widget _buildStepperCard(OrderStatus status, bool isDark) {
    const steps = [
      {'title': 'تم الاستلام', 'stage': 0},
      {'title': 'جاري التجهيز', 'stage': 0},
      {'title': 'جاهز للتوصيل', 'stage': 1},
      {'title': 'مع السائق', 'stage': 2},
    ];

    final currentStage = status.customerStage;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: steps.asMap().entries.map((entry) {
          final idx = entry.key;
          final s = entry.value;
          final stepStage = s['stage'] as int;
          final isCompleted = currentStage >= stepStage;
          final isCurrent = currentStage == stepStage && idx == currentStage;

          return Expanded(
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCompleted
                            ? AppColors.primary
                            : (isDark ? const Color(0xFF1E2838) : const Color(0xFFE5E7EB)),
                      ),
                      child: Center(
                        child: Icon(
                          isCompleted ? Icons.check_rounded : Icons.circle,
                          color: isCompleted ? Colors.white : AppColors.lightMutedText,
                          size: isCompleted ? 16 : 8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s['title'] as String,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCompleted
                            ? (isDark ? AppColors.darkText : AppColors.lightText)
                            : AppColors.lightMutedText,
                      ),
                    ),
                  ],
                ),
                if (idx < steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 18),
                      color: isCompleted
                          ? AppColors.primary
                          : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Live Map Card ──────────────────────────────────────────────────────────
  Widget _buildLiveMapCard(OrderModel order, bool isDark) {
    final customerLat = order.deliveryLatitude ?? 21.7588;
    final customerLng = order.deliveryLongitude ?? 39.1245;
    final customerPoint = LatLng(customerLat, customerLng);
    const storePoint = LatLng(21.7645, 39.1234);

    final driver = order.driver;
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

      // Customer Marker (Delivery Destination)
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
                'موقع التوصيل',
                style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            const Icon(Icons.location_on_rounded, color: Color(0xFFDC2626), size: 34),
          ],
        ),
      ),

      // Live Driver Marker with pulse effect
      if (driverPoint != null)
        Marker(
          point: driverPoint,
          width: 100,
          height: 70,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                      ),
                      child: Text(
                        'السائق: ${driver!.name.split(' ').first}',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.5),
                            blurRadius: 10,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.delivery_dining_rounded, color: Colors.white, size: 22),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with Live Pulse indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: hasDriverCoords ? const Color(0xFF10B981) : AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (hasDriverCoords ? const Color(0xFF10B981) : AppColors.primary).withValues(alpha: 0.6),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hasDriverCoords ? 'تتبع مسار السائق لحظياً' : 'موقع التوصيل على الخريطة',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              if (hasDriverCoords)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.radar_rounded, size: 12, color: Color(0xFF10B981)),
                      SizedBox(width: 4),
                      Text(
                        'مباشر',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Map Container
          Container(
            height: 240,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: driverPoint ?? customerPoint,
                      initialZoom: driverPoint != null ? 14.5 : 15.5,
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

                  // Floating Re-center and Zoom controls
                  Positioned(
                    top: 10,
                    left: 10,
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
                              final target = driverPoint ?? customerPoint;
                              _mapController.move(target, 16.0);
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

          // Google Maps external link button
          ElevatedButton.icon(
            onPressed: () {
              final targetLat = driverPoint?.latitude ?? customerLat;
              final targetLng = driverPoint?.longitude ?? customerLng;
              _openGoogleMaps(lat: targetLat, lng: targetLng);
            },
            icon: const Icon(Icons.directions_rounded, size: 16),
            label: Text(
              hasDriverCoords ? 'متابعة مسار السائق في Google Maps' : 'عرض موقع التوصيل في Google Maps',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  // ── Driver Info Card ───────────────────────────────────────────────────────
  Widget _buildDriverCard(OrderModel order, bool isDark) {
    final driver = order.driver!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF162338) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF93C5FD).withValues(alpha: 0.6)),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFF2563EB),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.delivery_dining_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      driver.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'مندوب التوصيل',
                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                      ),
                    ),
                  ],
                ),
                if (driver.vehicleType != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${driver.vehicleType} • ${driver.vehiclePlate ?? ''}',
                    style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                  ),
                ],
              ],
            ),
          ),
          if (driver.phone != null && driver.phone!.isNotEmpty)
            ElevatedButton.icon(
              onPressed: () => _makePhoneCall(driver.phone!),
              icon: const Icon(Icons.phone_rounded, size: 16),
              label: const Text('اتصال', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
              ),
            ),
        ],
      ),
    );
  }

  // ── Delivery Address Card ──────────────────────────────────────────────────
  Widget _buildDeliveryAddressCard(OrderModel order, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Iconsax.location, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('عنوان وبيانات التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Text(order.deliveryAddress, style: const TextStyle(fontSize: 13, height: 1.4)),
          if (order.notes != null && order.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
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
                    child: Text('ملاحظات: ${order.notes}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Items Card ─────────────────────────────────────────────────────────────
  Widget _buildItemsCard(OrderModel order, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Iconsax.bag_2, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('المنتجات المطلوبة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${order.items.length} أصناف',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: order.items.length,
            separatorBuilder: (_, __) => Divider(
              height: 18,
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder.withValues(alpha: 0.5),
            ),
            itemBuilder: (context, index) {
              final item = order.items[index];
              return Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: item.productImage,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 44,
                        height: 44,
                        color: isDark ? const Color(0xFF1E2838) : const Color(0xFFF3F4F6),
                        child: const Icon(Icons.shopping_bag_outlined, size: 20, color: AppColors.lightMutedText),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(
                          '${item.quantity} × ${item.price.toStringAsFixed(2)} ر.س',
                          style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${item.total.toStringAsFixed(2)} ر.س',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Financial Summary Card ─────────────────────────────────────────────────
  Widget _buildSummaryCard(OrderModel order, bool isDark) {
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
          const Row(
            children: [
              Icon(Iconsax.receipt, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('ملخص الحساب والفاتورة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          _buildReceiptRow('قيمة المنتجات', '${order.subtotal.toStringAsFixed(2)} ر.س', isDark),
          const SizedBox(height: 8),
          _buildReceiptRow(
            'رسوم التوصيل',
            order.deliveryFee > 0 ? '${order.deliveryFee.toStringAsFixed(2)} ر.س' : 'مجاني',
            isDark,
            valueColor: order.deliveryFee > 0 ? null : const Color(0xFF10B981),
          ),
          if (order.discount > 0) ...[
            const SizedBox(height: 8),
            _buildReceiptRow('خصم الكوبون', '-${order.discount.toStringAsFixed(2)} ر.س', isDark, valueColor: const Color(0xFFDC2626)),
          ],
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المبلغ الإجمالي:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(
                '${order.total.toStringAsFixed(2)} ر.س',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('طريقة الدفع:', style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
              Text(
                order.paymentMethod == 'CASH' ? 'الدفع نقداً عند الاستلام' : 'دفع إلكتروني',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, bool isDark, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText)),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: valueColor ?? (isDark ? AppColors.darkText : AppColors.lightText),
          ),
        ),
      ],
    );
  }

  // ── Cancel Order Dialog ───────────────────────────────────────────────────
  void _confirmCancel(BuildContext context, OrderModel order) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: const Text('هل أنت متأكد من رغبتك في إلغاء هذا الطلب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dCtx).pop(),
            child: const Text('تراجع'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () {
              Navigator.of(dCtx).pop();
              context.read<OrdersCubit>().cancelOrder(order.id, reason: 'طلب العميل الإلغاء');
            },
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );
  }
}
