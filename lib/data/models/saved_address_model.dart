class SavedAddressModel {
  final String id;
  final String title; // e.g. "المنزل", "العمل", "استراحة"
  final String fullAddress;
  final double latitude;
  final double longitude;
  final bool isDefault;
  final String? notes;

  const SavedAddressModel({
    required this.id,
    required this.title,
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'fullAddress': fullAddress,
        'latitude': latitude,
        'longitude': longitude,
        'isDefault': isDefault,
        'notes': notes,
      };

  factory SavedAddressModel.fromJson(Map<String, dynamic> json) => SavedAddressModel(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'عنوان',
        fullAddress: json['fullAddress'] as String? ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 21.7645,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 39.1234,
        isDefault: json['isDefault'] as bool? ?? false,
        notes: json['notes'] as String?,
      );

  SavedAddressModel copyWith({
    String? id,
    String? title,
    String? fullAddress,
    double? latitude,
    double? longitude,
    bool? isDefault,
    String? notes,
  }) {
    return SavedAddressModel(
      id: id ?? this.id,
      title: title ?? this.title,
      fullAddress: fullAddress ?? this.fullAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
      notes: notes ?? this.notes,
    );
  }
}
