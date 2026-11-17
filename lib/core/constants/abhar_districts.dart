class AbharDistrict {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final String description;

  const AbharDistrict({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.description,
  });

  factory AbharDistrict.fromJson(Map<String, dynamic> json) {
    return AbharDistrict(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 21.7645,
      lng: (json['lng'] as num?)?.toDouble() ?? 39.1234,
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lat': lat,
      'lng': lng,
      'description': description,
    };
  }
}

class AbharDistricts {
  static const List<AbharDistrict> list = [
    AbharDistrict(
      id: 'yaqoot',
      name: 'حي الياقوت',
      lat: 21.7700,
      lng: 39.1200,
      description: 'أبحر الشمالية - بالقرب من المتجر',
    ),
    AbharDistrict(
      id: 'emerald',
      name: 'حي الزمرد',
      lat: 21.7850,
      lng: 39.1100,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'sawari',
      name: 'حي الصواري',
      lat: 21.7550,
      lng: 39.1300,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'shati_obhur',
      name: 'حي الشاطئ (أبحر)',
      lat: 21.7400,
      lng: 39.1150,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'amwaj',
      name: 'حي الأمواج',
      lat: 21.8000,
      lng: 39.1050,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'lulu',
      name: 'حي اللؤلؤ',
      lat: 21.7900,
      lng: 39.0950,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'firdous',
      name: 'حي الفردوس',
      lat: 21.7600,
      lng: 39.1400,
      description: 'أبحر الشمالية',
    ),
    AbharDistrict(
      id: 'obhur_janubiyah',
      name: 'أبحر الجنوبية',
      lat: 21.7100,
      lng: 39.1250,
      description: 'جدة - أبحر الجنوبية',
    ),
    AbharDistrict(
      id: 'mohammadiyah',
      name: 'حي المحمدية',
      lat: 21.6500,
      lng: 39.1450,
      description: 'شمال جدة',
    ),
    AbharDistrict(
      id: 'naeem',
      name: 'حي النعيم',
      lat: 21.6200,
      lng: 39.1600,
      description: 'شمال جدة',
    ),
    AbharDistrict(
      id: 'hamdaniyyah',
      name: 'حي الحمدانية',
      lat: 21.7500,
      lng: 39.2100,
      description: 'شمال شرق جدة',
    ),
  ];
}
