import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

class ProductModel extends Equatable {
  final String id;
  final String name;
  final String? nameEn;
  final String? description;
  final double price;
  final double? oldPrice;
  final String _image;
  String get image => AppConstants.resolveImageUrl(_image);
  final String? badge;
  final bool isFeatured;
  final bool isActive;
  final String priceType;
  final int stock;
  final String? unit;
  final String? weight;
  final String? barcode;
  final String? sku;
  final bool isOnSale;
  final String? discountType;
  final double discountValue;
  final String categoryId;

  const ProductModel({
    required this.id,
    required this.name,
    this.nameEn,
    this.description,
    required this.price,
    this.oldPrice,
    required String image,
    this.badge,
    this.isFeatured = false,
    this.isActive = true,
    this.priceType = 'fixed',
    this.stock = 0,
    this.unit,
    this.weight,
    this.barcode,
    this.sku,
    this.isOnSale = false,
    this.discountType,
    this.discountValue = 0,
    required this.categoryId,
  }) : _image = image;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      oldPrice: (json['oldPrice'] as num?)?.toDouble(),
      image: AppConstants.resolveImageUrl(json['image']?.toString()),
      badge: json['badge']?.toString(),
      isFeatured: json['isFeatured'] == true,
      isActive: json['isActive'] != false,
      priceType: json['priceType']?.toString() ?? 'fixed',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      unit: json['unit']?.toString(),
      weight: json['weight']?.toString(),
      barcode: json['barcode']?.toString(),
      sku: json['sku']?.toString(),
      isOnSale: json['isOnSale'] == true,
      discountType: json['discountType']?.toString(),
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      categoryId: json['categoryId']?.toString() ?? '',
    );
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? nameEn,
    String? description,
    double? price,
    double? oldPrice,
    String? image,
    String? badge,
    bool? isFeatured,
    bool? isActive,
    String? priceType,
    int? stock,
    String? unit,
    String? weight,
    String? barcode,
    String? sku,
    bool? isOnSale,
    String? discountType,
    double? discountValue,
    String? categoryId,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nameEn: nameEn ?? this.nameEn,
      description: description ?? this.description,
      price: price ?? this.price,
      oldPrice: oldPrice ?? this.oldPrice,
      image: image ?? _image,
      badge: badge ?? this.badge,
      isFeatured: isFeatured ?? this.isFeatured,
      isActive: isActive ?? this.isActive,
      priceType: priceType ?? this.priceType,
      stock: stock ?? this.stock,
      unit: unit ?? this.unit,
      weight: weight ?? this.weight,
      barcode: barcode ?? this.barcode,
      sku: sku ?? this.sku,
      isOnSale: isOnSale ?? this.isOnSale,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nameEn': nameEn,
      'description': description,
      'price': price,
      'oldPrice': oldPrice,
      'image': image,
      'badge': badge,
      'isFeatured': isFeatured,
      'isActive': isActive,
      'priceType': priceType,
      'stock': stock,
      'unit': unit,
      'weight': weight,
      'barcode': barcode,
      'sku': sku,
      'isOnSale': isOnSale,
      'discountType': discountType,
      'discountValue': discountValue,
      'categoryId': categoryId,
    };
  }

  @override
  List<Object?> get props => [
        id,
        name,
        price,
        oldPrice,
        isFeatured,
        isActive,
        stock,
        unit,
        weight,
        barcode,
        sku,
        isOnSale,
        categoryId,
      ];
}
