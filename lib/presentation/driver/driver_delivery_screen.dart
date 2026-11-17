import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/order_model.dart';
import '../../data/services/osm_map_service.dart';
import '../../logic/driver/driver_cubit.dart';
import '../../logic/driver/driver_state.dart';
import '../../logic/products/products_cubit.dart';

class DriverDeliveryScreen extends StatefulWidget {
  final OrderModel order;

  const DriverDeliveryScreen({super.key, required this.order});

  @override
  State<DriverDeliveryScreen> createState() => _DriverDeliveryScreenState();
}

class _DriverDeliveryScreenState extends State<DriverDeliveryScreen> {
  late final MapController _mapController;
  LatLng? _driverLocation;
  List<LatLng> _routePoints = [];
  double? _routeDistanceKm;
  int? _routeDurationMin;
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initDriverRoute();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initDriverRoute() async {
    final destLat = widget.order.deliveryLatitude ?? 21.7645;
    final destLng = widget.order.deliveryLongitude ?? 39.1234;
    final customerPos = LatLng(destLat, destLng);

    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        setState(() {
          _driverLocation = LatLng(lastKnown.latitude, lastKnown.longitude);
        });
      }

      final fresh = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        setState(() {
          _driverLocation = LatLng(fresh.latitude, fresh.longitude);
        });
      }
      if (mounted) {
        context.read<DriverCubit>().sendLocation(fresh.latitude, fresh.longitude);
      }
    } catch (_) {}

    final startPos = _driverLocation ?? const LatLng(21.7645, 39.1234);

    if (mounted) setState(() => _isLoadingRoute = true);
    final route = await OsmMapService.getDrivingRoute(start: startPos, end: customerPos);
    if (mounted) {
      setState(() {
        _isLoadingRoute = false;
        if (route != null) {
          _routePoints = route.points;
          _routeDistanceKm = route.distanceKm;
          _routeDurationMin = route.durationMinutes;
        }
      });
    }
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

  Future<void> _openGoogleMaps(OrderModel order) async {
    Uri uri;
    if (order.deliveryLatitude != null && order.deliveryLongitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${order.deliveryLatitude},${order.deliveryLongitude}',
      );
    } else {
      final query = Uri.encodeComponent('${order.deliveryAddress}, أبحر, جدة');
      uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    }

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('العنوان: ${order.deliveryAddress}')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('العنوان: ${order.deliveryAddress}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<DriverCubit, DriverState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: AppColors.destructive),
          );
          context.read<DriverCubit>().clearError();
        }
      },
      builder: (context, state) {
        final currentOrder = state.orders.where((o) => o.id == widget.order.id).firstOrNull ?? widget.order;
        final isUpdating = state.updatingOrderId == currentOrder.id;
        final formattedDate = DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(currentOrder.createdAt);

        return Scaffold(
          appBar: AppBar(
            title: Text('توصيل طلب #${currentOrder.orderNumber}'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status & ETA Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [AppColors.cardShadow],
                      border: Border.all(color: currentOrder.status.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('حالة التوصيل', style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: currentOrder.status.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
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

                  // Customer Contact & Destination Box
                  _buildSectionContainer(
                    title: 'العميل ووجهة التوصيل',
                    icon: Icons.person_pin_circle_rounded,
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
                              icon: const Icon(Icons.phone_in_talk_rounded, size: 16),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_rounded, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentOrder.deliveryAddress,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'أبحر الشمالية / الجنوبية، جدة',
                                    style: TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Interactive Map Card with Live Driving Route
                        Builder(
                          builder: (context) {
                            final customerPos = LatLng(
                              currentOrder.deliveryLatitude ?? 21.7645,
                              currentOrder.deliveryLongitude ?? 39.1234,
                            );

                            return Container(
                              height: 230,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E2838) : const Color(0xFFE3EDF7),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                                  width: 1.5,
                                ),
                                boxShadow: const [AppColors.cardShadow],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Stack(
                                  children: [
                                    FlutterMap(
                                      mapController: _mapController,
                                      options: MapOptions(
                                        initialCenter: customerPos,
                                        initialZoom: 14.5,
                                        minZoom: 10.0,
                                        maxZoom: 18.0,
                                      ),
                                      children: [
                                        TileLayer(
                                          urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                                          userAgentPackageName: 'com.durraabhar.app',
                                          maxZoom: 19,
                                          fallbackUrl: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                                          subdomains: const ['a', 'b', 'c'],
                                        ),
                                        if (_routePoints.isNotEmpty)
                                          PolylineLayer(
                                            polylines: [
                                              Polyline(
                                                points: _routePoints,
                                                strokeWidth: 4.5,
                                                color: const Color(0xFF2563EB),
                                              ),
                                            ],
                                          ),
                                        MarkerLayer(
                                          markers: [
                                            // Customer destination pin
                                            Marker(
                                              point: customerPos,
                                              width: 44,
                                              height: 44,
                                              child: const Icon(
                                                Icons.location_on_rounded,
                                                color: AppColors.primary,
                                                size: 42,
                                              ),
                                            ),
                                            // Driver live GPS pin
                                            if (_driverLocation != null)
                                              Marker(
                                                point: _driverLocation!,
                                                width: 36,
                                                height: 36,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF10B981),
                                                    shape: BoxShape.circle,
                                                    border: Border.all(color: Colors.white, width: 2.5),
                                                    boxShadow: const [
                                                      BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                                                    ],
                                                  ),
                                                  child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 20),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    // Route distance & time badge / loading
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.black.withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.95),
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: const [
                                            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                                          ],
                                        ),
                                        child: _isLoadingRoute
                                            ? const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  SizedBox(
                                                    width: 12,
                                                    height: 12,
                                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
                                                  ),
                                                  SizedBox(width: 6),
                                                  Text('حساب المسار...', style: TextStyle(fontSize: 11)),
                                                ],
                                              )
                                            : Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.directions_car_rounded, size: 14, color: Color(0xFF2563EB)),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    _routeDistanceKm != null && _routeDurationMin != null
                                                        ? '${_routeDistanceKm!.toStringAsFixed(1)} كم • $_routeDurationMin دقيقة'
                                                        : 'مسار التوصيل المباشر',
                                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),

                                    // Recenter & Zoom Controls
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
                                                if (_driverLocation != null) {
                                                  _mapController.move(_driverLocation!, 15.5);
                                                } else {
                                                  _mapController.move(customerPos, 15.5);
                                                }
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.all(6),
                                                child: Icon(Icons.my_location_rounded, size: 18, color: AppColors.primary),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Material(
                                            color: isDark ? const Color(0xFF1E2838) : Colors.white,
                                            borderRadius: BorderRadius.circular(8),
                                            elevation: 2,
                                            child: InkWell(
                                              borderRadius: BorderRadius.circular(8),
                                              onTap: () {
                                                final zoom = (_mapController.camera.zoom + 1).clamp(10.0, 19.0);
                                                _mapController.move(_mapController.camera.center, zoom);
                                              },
                                              child: const Padding(
                                                padding: EdgeInsets.all(6),
                                                child: Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),

                        // Navigation Button
                        OutlinedButton.icon(
                          onPressed: () => _openGoogleMaps(currentOrder),
                          icon: const Icon(Icons.navigation_rounded, size: 18, color: AppColors.primary),
                          label: const Text(
                            'توجيه صوتي وملاحة في خرائط Google',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),

                        if (currentOrder.notes != null && currentOrder.notes!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFEFF3F0),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: AppColors.primary),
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

                  // Payment & Cash Collection Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: currentOrder.paymentMethod == 'CASH'
                          ? (isDark ? const Color(0xFF2E2312) : const Color(0xFFFFFBEB))
                          : (isDark ? AppColors.darkCard : Colors.white),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: currentOrder.paymentMethod == 'CASH'
                            ? const Color(0xFFF59E0B)
                            : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                        width: currentOrder.paymentMethod == 'CASH' ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              currentOrder.paymentMethod == 'CASH'
                                  ? Icons.payments_rounded
                                  : Icons.credit_card_rounded,
                              color: currentOrder.paymentMethod == 'CASH'
                                  ? const Color(0xFFD97706)
                                  : AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              currentOrder.paymentMethod == 'CASH'
                                  ? 'الدفع نقدًا عند التسليم (كاش)'
                                  : 'تم الدفع مسبقًا إلكترونيًا',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: currentOrder.paymentMethod == 'CASH'
                                    ? const Color(0xFFB45309)
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              currentOrder.paymentMethod == 'CASH'
                                  ? 'المبلغ المطلوب تحصيله من العميل:'
                                  : 'المبلغ الإجمالي:',
                              style: const TextStyle(fontSize: 13),
                            ),
                            Text(
                              '${currentOrder.total.toStringAsFixed(2)} ر.س',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: currentOrder.paymentMethod == 'CASH'
                                    ? const Color(0xFFB45309)
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Order items list
                  _buildSectionContainer(
                    title: 'محتويات الطلب (${currentOrder.items.length})',
                    icon: Icons.shopping_bag_outlined,
                    isDark: isDark,
                    child: Column(
                      children: currentOrder.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${item.quantity}x ${item.productName}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                  ),
                  const SizedBox(height: 28),

                  // Big Driver Progression Action Button
                  if (currentOrder.status == OrderStatus.assigned)
                    ElevatedButton.icon(
                      onPressed: isUpdating
                          ? null
                          : () => context
                              .read<DriverCubit>()
                              .updateStatus(currentOrder.id, OrderStatus.pickedUp),
                      icon: const Icon(Icons.inventory_2_rounded, size: 20),
                      label: const Text('استلمت الطلب من المتجر'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    )
                  else if (currentOrder.status == OrderStatus.pickedUp)
                    ElevatedButton.icon(
                      onPressed: isUpdating
                          ? null
                          : () => context
                              .read<DriverCubit>()
                              .updateStatus(currentOrder.id, OrderStatus.onTheWay),
                      icon: const Icon(Icons.two_wheeler_rounded, size: 20),
                      label: const Text('الانطلاق بالطلب للعميل'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        minimumSize: const Size.fromHeight(52),
                      ),
                    )
                  else if (currentOrder.status == OrderStatus.onTheWay)
                    ElevatedButton.icon(
                      onPressed: isUpdating
                          ? null
                          : () => _confirmDelivered(context, currentOrder),
                      icon: const Icon(Icons.check_circle_rounded, size: 20),
                      label: Text(
                        currentOrder.paymentMethod == 'CASH'
                            ? 'تم تحصيل ${currentOrder.total.toStringAsFixed(0)} ر.س والتسليم'
                            : 'تم تسليم الطلب للعميل',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(52),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_rounded, color: AppColors.primary, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'تم تسليم هذا الطلب بنجاح',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (currentOrder.status != OrderStatus.delivered) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showReportIssueDialog(context, currentOrder),
                      icon: const Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFDC2626)),
                      label: const Text('الإبلاغ عن مشكلة في التوصيل', style: TextStyle(color: Color(0xFFDC2626))),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFDC2626)),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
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
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  void _confirmDelivered(BuildContext context, OrderModel order) {
    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: const Text('تأكيد تسليم الطلب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('هل تم تسليم الطلب للعميل بالكامل؟'),
              if (order.paymentMethod == 'CASH') ...[
                const SizedBox(height: 10),
                Text(
                  '⚠️ يرجى التأكد من استلام مبلغ: ${order.total.toStringAsFixed(2)} ر.س نقدًا من العميل.',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('تراجع'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dContext).pop();
                final success = await context.read<DriverCubit>().updateStatus(order.id, OrderStatus.delivered);
                if (success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم تسليم الطلب بنجاح! شكراً لجهودك.'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                  Navigator.of(context).pop();
                }
              },
              child: const Text('نعم، تم التسليم'),
            ),
          ],
        );
      },
    );
  }

  void _showReportIssueDialog(BuildContext context, OrderModel order) {
    final storeReasons = context.read<ProductsCubit>().state.settings.driverIssueReasons;
    final reasons = storeReasons.isNotEmpty
        ? storeReasons
        : [
            'العميل لا يجيب على الاتصال',
            'عنوان التوصيل غير واضح أو خاطئ',
            'عطل مفاجئ في وسيلة التوصيل',
            'صنف تالف أو تسرب في الطلب',
            'أخرى',
          ];
    String selectedReason = reasons.first;

    showDialog(
      context: context,
      builder: (dContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('الإبلاغ عن مشكلة'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('حدد المشكلة التي تواجهك ليتم إخطار المتجر والإدارة فوراً:'),
                  const SizedBox(height: 12),
                  ...reasons.map((r) {
                    final isSelected = r == selectedReason;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedReason = r),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                              color: isSelected ? const Color(0xFFDC2626) : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                r,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dContext).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم إرسال البلاغ: $selectedReason إلى الإدارة للمتابعة'),
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                  child: const Text('إرسال البلاغ'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
