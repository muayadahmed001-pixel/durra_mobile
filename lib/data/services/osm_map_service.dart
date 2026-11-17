import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

class PlaceSearchResult {
  final String title;
  final String? subtitle;
  final double lat;
  final double lng;

  const PlaceSearchResult({
    required this.title,
    this.subtitle,
    required this.lat,
    required this.lng,
  });
}

class OsmRouteResult {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;

  const OsmRouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}

/// Real Dynamic Geocoding, Places Autocomplete & Driving Navigation
class OsmMapService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      headers: {'User-Agent': 'DurraAbharApp/3.5'},
    ),
  );

  /// 1. Dynamic Reverse Geocoding (Converts GPS coordinates into actual Arabic address)
  static Future<String> reverseGeocode({
    required double lat,
    required double lng,
  }) async {
    // A. Photon reverse geocoding for exact street name & locality
    try {
      final res = await _dio.get(
        'https://photon.komoot.io/reverse',
        queryParameters: {
          'lat': lat,
          'lon': lng,
          'lang': 'default',
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final features = (res.data['features'] as List?) ?? [];
        if (features.isNotEmpty) {
          final props = features[0]['properties'] as Map<String, dynamic>?;
          if (props != null) {
            final street = props['street'] as String?;
            final name = props['name'] as String?;
            final locality = props['locality'] as String? ?? props['district'] as String?;
            final city = props['city'] as String? ?? 'جدة';

            final parts = <String>[];
            if (name != null && name.isNotEmpty && name != locality) {
              parts.add(name);
            }
            if (street != null && street.isNotEmpty && street != name) {
              parts.add(street);
            }
            if (locality != null && locality.isNotEmpty) {
              parts.add(locality);
            }
            if (city.isNotEmpty && !parts.contains(city)) {
              parts.add(city);
            }

            if (parts.isNotEmpty) {
              return parts.join('، ');
            }
          }
        }
      }
    } catch (_) {}

    // B. BigDataCloud reverse geocoding
    try {
      final res = await _dio.get(
        'https://api.bigdatacloud.net/data/reverse-geocode-client',
        queryParameters: {
          'latitude': lat,
          'longitude': lng,
          'localityLanguage': 'ar',
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final data = res.data as Map<String, dynamic>;
        final adminList = (data['localityInfo']?['administrative'] as List?) ?? [];

        String? districtName;
        for (final item in adminList.reversed) {
          final level = item['adminLevel'] as int?;
          if (level != null && level >= 7) {
            final n = item['name'] as String?;
            if (n != null && n.isNotEmpty && n != 'السعودية' && n != 'منطقة مكة المكرمة') {
              districtName = n;
              break;
            }
          }
        }

        final city = data['city'] ?? data['locality'] ?? 'جدة';
        if (districtName != null && districtName.isNotEmpty) {
          return districtName == city ? city : '$districtName، $city';
        }
        return '$city، المملكة العربية السعودية';
      }
    } catch (_) {}

    // C. Clean coordinates fallback without hardcoded names
    return 'موقع على الخريطة (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
  }

  /// 2. Places Search & Real Autocomplete (Within Jeddah & surrounding region)
  static Future<List<PlaceSearchResult>> searchPlaces(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    try {
      final res = await _dio.get(
        'https://photon.komoot.io/api/',
        queryParameters: {
          'q': cleanQuery,
          'limit': 10,
          'bbox': '38.8,21.0,39.6,22.1', // Jeddah & Abhar geographic bounding box
          'lat': 21.7588,
          'lon': 39.1245,
          'lang': 'default',
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final features = (res.data['features'] as List?) ?? [];
        final results = <PlaceSearchResult>[];

        for (final f in features) {
          final props = f['properties'] as Map<String, dynamic>?;
          final geom = f['geometry'] as Map<String, dynamic>?;
          final coords = (geom?['coordinates'] as List?);

          if (props != null && coords != null && coords.length >= 2) {
            final lng = (coords[0] as num).toDouble();
            final lat = (coords[1] as num).toDouble();
            final name = props['name'] as String? ?? props['street'] as String? ?? cleanQuery;
            final locality = props['locality'] as String? ?? props['district'] as String? ?? props['city'] as String?;
            final street = props['street'] as String?;

            String? subtitle = locality;
            if (street != null && street != name) {
              subtitle = locality != null ? '$street، $locality' : street;
            }

            results.add(
              PlaceSearchResult(
                title: name,
                subtitle: subtitle,
                lat: lat,
                lng: lng,
              ),
            );
          }
        }
        return results;
      }
    } catch (_) {}

    return [];
  }

  /// 3. Free Driving Navigation & Route Polyline via OSRM
  static Future<OsmRouteResult?> getDrivingRoute({
    required LatLng start,
    required LatLng end,
  }) async {
    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';
      final res = await _dio.get(url);

      if (res.statusCode == 200 && res.data != null) {
        final data = res.data as Map<String, dynamic>;
        final routes = (data['routes'] as List?) ?? [];
        if (routes.isNotEmpty) {
          final first = routes[0] as Map<String, dynamic>;
          final distanceMeters = (first['distance'] as num?)?.toDouble() ?? 0.0;
          final durationSec = (first['duration'] as num?)?.toInt() ?? 0;

          final geometry = first['geometry'] as Map<String, dynamic>?;
          final coordinates = (geometry?['coordinates'] as List?) ?? [];
          final polylinePoints = <LatLng>[];

          for (final c in coordinates) {
            if (c is List && c.length >= 2) {
              polylinePoints.add(LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()));
            }
          }

          return OsmRouteResult(
            points: polylinePoints,
            distanceKm: distanceMeters / 1000.0,
            durationMinutes: (durationSec / 60.0).round(),
          );
        }
      }
    } catch (_) {}
    return null;
  }
}
