import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/abhar_districts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/osm_map_service.dart';

/// Interactive Dynamic Map & Live GPS Pin Picker with Real Autocomplete Search
class GoogleMapAddressPicker extends StatefulWidget {
  final double currentLat;
  final double currentLng;
  final AbharDistrict? selectedDistrict;
  final List<AbharDistrict>? districts;
  final Function(AbharDistrict district)? onDistrictSelected;
  final Function(double lat, double lng, String addressName) onLocationChanged;

  const GoogleMapAddressPicker({
    super.key,
    required this.currentLat,
    required this.currentLng,
    this.selectedDistrict,
    this.districts,
    this.onDistrictSelected,
    required this.onLocationChanged,
  });

  @override
  State<GoogleMapAddressPicker> createState() => _GoogleMapAddressPickerState();
}

class _GoogleMapAddressPickerState extends State<GoogleMapAddressPicker> {
  late double _lat;
  late double _lng;
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  bool _isLocating = false;
  bool _isSearching = false;
  bool _isResolvingAddress = false;
  String _currentAddressText = 'جاري تحديد العنوان...';
  List<PlaceSearchResult> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _lat = widget.currentLat != 0.0 ? widget.currentLat : 21.7588;
    _lng = widget.currentLng != 0.0 ? widget.currentLng : 39.1245;
    _mapController = MapController();
    _resolveAddress(_lat, _lng);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _resolveAddress(double lat, double lng) async {
    setState(() => _isResolvingAddress = true);
    try {
      final realAddress = await OsmMapService.reverseGeocode(lat: lat, lng: lng);
      if (mounted && _lat == lat && _lng == lng) {
        setState(() {
          _currentAddressText = realAddress;
          _isResolvingAddress = false;
        });
        widget.onLocationChanged(lat, lng, realAddress);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isResolvingAddress = false);
      }
    }
  }

  void _updateLocation(double lat, double lng, {String? customAddress}) {
    setState(() {
      _lat = lat;
      _lng = lng;
      _searchResults = [];
      _searchController.clear();
      if (customAddress != null) {
        _currentAddressText = customAddress;
      }
    });

    if (customAddress != null) {
      widget.onLocationChanged(lat, lng, customAddress);
    } else {
      _resolveAddress(lat, lng);
    }
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    final query = val.trim();
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      final results = await OsmMapService.searchPlaces(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  Future<void> _locateCurrentPosition() async {
    setState(() => _isLocating = true);

    try {
      // 1. Check & Request Permissions first
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('أذونات الموقع مرفوضة، يرجى تفعيلها من إعدادات الهاتف'),
              backgroundColor: AppColors.destructive,
              action: SnackBarAction(
                label: 'فتح الإعدادات',
                textColor: Colors.white,
                onPressed: () => Geolocator.openAppSettings(),
              ),
            ),
          );
        }
        setState(() => _isLocating = false);
        return;
      }

      // 2. Check if Location Services (GPS) are enabled
      bool serviceEnabled = false;
      try {
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      } catch (_) {}

      if (!serviceEnabled) {
        // Try getting last known position before prompting to open settings
        Position? cachedPos;
        try {
          cachedPos = await Geolocator.getLastKnownPosition();
        } catch (_) {}

        if (cachedPos != null) {
          _lat = cachedPos.latitude;
          _lng = cachedPos.longitude;
          _mapController.move(LatLng(cachedPos.latitude, cachedPos.longitude), 16.5);
          _updateLocation(cachedPos.latitude, cachedPos.longitude);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('تم تحديد موقعك التقريبي بنجاح'),
                backgroundColor: AppColors.primary,
                duration: Duration(seconds: 2),
              ),
            );
          }
          setState(() => _isLocating = false);
          return;
        }

        // Prompt user with direct button to enable Location Services (GPS)
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('يرجى تفعيل زر الموقع (GPS) من شريط الإشعارات لتحديد موقعك بدقة'),
              backgroundColor: AppColors.warning,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'تفعيل الآن',
                textColor: Colors.white,
                onPressed: () => Geolocator.openLocationSettings(),
              ),
            ),
          );
        }

        // Smoothly center on Obhur default so customer is never stuck
        _lat = 21.7583;
        _lng = 39.1332;
        _mapController.move(const LatLng(21.7583, 39.1332), 16.0);
        _updateLocation(21.7583, 39.1332);
        setState(() => _isLocating = false);
        return;
      }

      // Fast immediate fix from last known position if available
      Position? position;
      try {
        position = await Geolocator.getLastKnownPosition();
        if (position != null) {
          _lat = position.latitude;
          _lng = position.longitude;
          _mapController.move(LatLng(position.latitude, position.longitude), 16.5);
          _updateLocation(position.latitude, position.longitude);
        }
      } catch (_) {}

      // Fetch fresh GPS coordinates
      try {
        final freshPosition = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 6),
          ),
        );
        position = freshPosition;
        _lat = freshPosition.latitude;
        _lng = freshPosition.longitude;
        _mapController.move(LatLng(freshPosition.latitude, freshPosition.longitude), 16.5);
        _updateLocation(freshPosition.latitude, freshPosition.longitude);
      } catch (_) {
        if (position == null) {
          try {
            final fallbackPosition = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.low,
                timeLimit: Duration(seconds: 4),
              ),
            );
            position = fallbackPosition;
            _lat = fallbackPosition.latitude;
            _lng = fallbackPosition.longitude;
            _mapController.move(LatLng(fallbackPosition.latitude, fallbackPosition.longitude), 16.5);
            _updateLocation(fallbackPosition.latitude, fallbackPosition.longitude);
          } catch (_) {}
        }
      }

      if (position != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Expanded(child: Text('تم تحديد موقعك الفعلي عبر GPS وتحديث العنوان تلقائياً')),
              ],
            ),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 3),
          ),
        );
      } else if (mounted) {
        _lat = 21.7583;
        _lng = 39.1332;
        _mapController.move(const LatLng(21.7583, 39.1332), 16.0);
        _updateLocation(21.7583, 39.1332);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر تحديد موقع GPS المباشر: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _openExternalGoogleMaps() async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$_lat,$_lng');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Search & Autocomplete Input ──
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
            boxShadow: const [AppColors.cardShadow],
          ),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'ابحث عن شارع، حي، معلم أو عنوان...',
                  prefixIcon: const Icon(Iconsax.search_normal_1, size: 18, color: AppColors.primary),
                  suffixIcon: _isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                          ),
                        )
                      : _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchResults = []);
                              },
                            )
                          : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),

              // Search Suggestions Dropdown List
              if (_searchResults.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 220),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: _searchResults.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder.withValues(alpha: 0.5),
                    ),
                    itemBuilder: (context, index) {
                      final item = _searchResults[index];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Iconsax.location, size: 18, color: AppColors.primary),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        subtitle: item.subtitle != null
                            ? Text(
                                item.subtitle!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
                                ),
                              )
                            : null,
                        onTap: () {
                          final fullAddress = item.subtitle != null
                              ? '${item.title}، ${item.subtitle}'
                              : item.title;
                          _updateLocation(item.lat, item.lng, customAddress: fullAddress);
                          _mapController.move(LatLng(item.lat, item.lng), 16.0);
                          setState(() => _searchResults = []);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // ── Real Interactive Map Card ──
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E2838) : const Color(0xFFE3EDF7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1.5,
            ),
            boxShadow: const [AppColors.cardShadow],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(_lat, _lng),
                    initialZoom: 15.5,
                    minZoom: 10.0,
                    maxZoom: 18.0,
                    onTap: (tapPosition, point) {
                      _updateLocation(point.latitude, point.longitude);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.durraabhar.app',
                      maxZoom: 19,
                      fallbackUrl: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c'],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(_lat, _lng),
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.primary,
                            size: 46,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Map Zoom Controls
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
                      const SizedBox(height: 4),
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
                    ],
                  ),
                ),

                // Map Header Badge
                Positioned(
                  top: 10,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black.withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.touch_app_rounded, size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'انقر على الخريطة لتثبيت مكان التوصيل',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // View in Google Maps Button
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Material(
                    color: isDark ? Colors.black87 : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    elevation: 3,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _openExternalGoogleMaps,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.open_in_new_rounded, size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'خرائط Google',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : AppColors.lightText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // ── Action Button: Current Location GPS ──
        ElevatedButton.icon(
          onPressed: _isLocating ? null : _locateCurrentPosition,
          icon: _isLocating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.my_location_rounded, size: 18),
          label: Text(
            _isLocating ? 'جاري تحديد موقعك الفعلي...' : 'تحديد موقعي الحالي بالـ GPS تلقائياً',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 2,
          ),
        ),

        const SizedBox(height: 10),

        // ── Real Address Name Display Box ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightSecondary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _isResolvingAddress
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    )
                  : const Icon(Iconsax.location_tick, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'العنوان الجغرافي المحدد:',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isResolvingAddress ? 'جاري قراءة تفاصيل الشارع والحي...' : _currentAddressText,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
