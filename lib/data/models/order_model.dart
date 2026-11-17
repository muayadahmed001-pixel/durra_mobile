import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  assigned,
  pickedUp,
  onTheWay,
  delivered,
  cancelled;

  static OrderStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'PENDING':
        return OrderStatus.pending;
      case 'CONFIRMED':
        return OrderStatus.confirmed;
      case 'PREPARING':
        return OrderStatus.preparing;
      case 'READY':
        return OrderStatus.ready;
      case 'ASSIGNED':
        return OrderStatus.assigned;
      case 'PICKED_UP':
        return OrderStatus.pickedUp;
      case 'ON_THE_WAY':
        return OrderStatus.onTheWay;
      case 'DELIVERED':
        return OrderStatus.delivered;
      case 'CANCELLED':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  String toServerString() {
    switch (this) {
      case OrderStatus.pending:
        return 'PENDING';
      case OrderStatus.confirmed:
        return 'CONFIRMED';
      case OrderStatus.preparing:
        return 'PREPARING';
      case OrderStatus.ready:
        return 'READY';
      case OrderStatus.assigned:
        return 'ASSIGNED';
      case OrderStatus.pickedUp:
        return 'PICKED_UP';
      case OrderStatus.onTheWay:
        return 'ON_THE_WAY';
      case OrderStatus.delivered:
        return 'DELIVERED';
      case OrderStatus.cancelled:
        return 'CANCELLED';
    }
  }

  String get arabicLabel {
    switch (this) {
      case OrderStatus.pending:
        return 'قيد الانتظار';
      case OrderStatus.confirmed:
        return 'تم التأكيد';
      case OrderStatus.preparing:
        return 'جاري التجهيز';
      case OrderStatus.ready:
        return 'جاهز للتوصيل';
      case OrderStatus.assigned:
        return 'تم تعيين سائق';
      case OrderStatus.pickedUp:
        return 'استلمه السائق';
      case OrderStatus.onTheWay:
        return 'في الطريق إليك';
      case OrderStatus.delivered:
        return 'تم التوصيل';
      case OrderStatus.cancelled:
        return 'تم الإلغاء';
    }
  }

  Color get color {
    switch (this) {
      case OrderStatus.pending:
        return const Color(0xFFF59E0B);
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        return const Color(0xFF3B82F6);
      case OrderStatus.ready:
      case OrderStatus.assigned:
        return const Color(0xFF8B5CF6);
      case OrderStatus.pickedUp:
      case OrderStatus.onTheWay:
        return const Color(0xFF087F5B);
      case OrderStatus.delivered:
        return const Color(0xFF10B981);
      case OrderStatus.cancelled:
        return const Color(0xFFEF4444);
    }
  }

  int get customerStage {
    if (this == OrderStatus.pending || this == OrderStatus.confirmed || this == OrderStatus.preparing) {
      return 0; // Preparing
    }
    if (this == OrderStatus.ready || this == OrderStatus.assigned) {
      return 1; // Ready
    }
    if (this == OrderStatus.pickedUp || this == OrderStatus.onTheWay) {
      return 2; // On the way
    }
    if (this == OrderStatus.delivered) {
      return 3; // Delivered
    }
    return -1; // Cancelled
  }

  bool get isActive => this != OrderStatus.delivered && this != OrderStatus.cancelled;
}

class OrderItemModel extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;
  final double total;
  final String? notes;

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    required this.total,
    this.notes,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? '',
      productImage: AppConstants.resolveImageUrl(json['productImage']?.toString()),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
    );
  }

  @override
  List<Object?> get props => [id, productId, productName, quantity, total];
}

class DriverInfoModel extends Equatable {
  final String id;
  final String name;
  final String? phone;
  final double? currentLatitude;
  final double? currentLongitude;
  final String? vehicleType;
  final String? vehiclePlate;

  const DriverInfoModel({
    required this.id,
    required this.name,
    this.phone,
    this.currentLatitude,
    this.currentLongitude,
    this.vehicleType,
    this.vehiclePlate,
  });

  factory DriverInfoModel.fromJson(Map<String, dynamic> json) {
    return DriverInfoModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      currentLatitude: (json['currentLatitude'] as num?)?.toDouble(),
      currentLongitude: (json['currentLongitude'] as num?)?.toDouble(),
      vehicleType: json['vehicleType']?.toString(),
      vehiclePlate: json['vehiclePlate']?.toString(),
    );
  }

  @override
  List<Object?> get props => [id, name, phone, currentLatitude, currentLongitude];
}

class OrderModel extends Equatable {
  final String id;
  final String orderNumber;
  final OrderStatus status;
  final String paymentMethod;
  final String paymentStatus;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final String? couponCode;
  final double total;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? notes;
  final DateTime createdAt;
  final List<OrderItemModel> items;
  final DriverInfoModel? driver;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    this.paymentMethod = 'CASH',
    this.paymentStatus = 'PENDING',
    required this.subtotal,
    required this.deliveryFee,
    this.discount = 0.0,
    this.couponCode,
    required this.total,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.notes,
    required this.createdAt,
    this.items = const [],
    this.driver,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? '',
      status: OrderStatus.fromString(json['status']?.toString() ?? 'PENDING'),
      paymentMethod: json['paymentMethod']?.toString() ?? 'CASH',
      paymentStatus: json['paymentStatus']?.toString() ?? 'PENDING',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      couponCode: json['couponCode']?.toString(),
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      customerName: json['customerName']?.toString() ?? '',
      customerPhone: json['customerPhone']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      notes: json['notes']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      items: (json['items'] as List<dynamic>?)
              ?.map((item) => OrderItemModel.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
      driver: json['driver'] != null
          ? DriverInfoModel.fromJson(json['driver'] as Map<String, dynamic>)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, orderNumber, status, total, items, driver];
}
