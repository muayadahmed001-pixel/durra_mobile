import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

class CategoryModel extends Equatable {
  final String id;
  final String name;
  final String? nameEn;
  final String? icon;
  final String? image;
  final String? description;
  final String? color;
  final int sortOrder;
  final bool isActive;

  const CategoryModel({
    required this.id,
    required this.name,
    this.nameEn,
    this.icon,
    this.image,
    this.description,
    this.color,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString(),
      icon: json['icon']?.toString(),
      image: json['image'] != null ? AppConstants.resolveImageUrl(json['image']?.toString()) : null,
      description: json['description']?.toString(),
      color: json['color']?.toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] != false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nameEn': nameEn,
      'icon': icon,
      'image': image,
      'description': description,
      'color': color,
      'sortOrder': sortOrder,
      'isActive': isActive,
    };
  }

  @override
  List<Object?> get props => [id, name, sortOrder, isActive];
}
