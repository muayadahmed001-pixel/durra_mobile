import 'package:equatable/equatable.dart';

enum UserRole { customer, driver, staff, admin }

class UserModel extends Equatable {
  final String id;
  final String email;
  final String name;
  final String phone;
  final UserRole role;
  final String? address;
  final String? avatar;
  final bool isActive;
  final bool isAvailable;
  final String? vehicleType;
  final String? vehiclePlate;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.phone,
    required this.role,
    this.address,
    this.avatar,
    this.isActive = true,
    this.isAvailable = false,
    this.vehicleType,
    this.vehiclePlate,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    UserRole parsedRole = UserRole.customer;
    final r = (json['role'] ?? 'CUSTOMER').toString().toUpperCase();
    if (r == 'ADMIN') {
      parsedRole = UserRole.admin;
    } else if (r == 'STAFF') {
      parsedRole = UserRole.staff;
    } else if (r == 'DRIVER') {
      parsedRole = UserRole.driver;
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: parsedRole,
      address: json['address']?.toString(),
      avatar: json['avatar']?.toString(),
      isActive: json['isActive'] != false,
      isAvailable: json['isAvailable'] == true,
      vehicleType: json['vehicleType']?.toString(),
      vehiclePlate: json['vehiclePlate']?.toString(),
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    UserRole? role,
    String? address,
    String? avatar,
    bool? isActive,
    bool? isAvailable,
    String? vehicleType,
    String? vehiclePlate,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      address: address ?? this.address,
      avatar: avatar ?? this.avatar,
      isActive: isActive ?? this.isActive,
      isAvailable: isAvailable ?? this.isAvailable,
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'role': role.name.toUpperCase(),
      'address': address,
      'avatar': avatar,
      'isActive': isActive,
      'isAvailable': isAvailable,
      'vehicleType': vehicleType,
      'vehiclePlate': vehiclePlate,
    };
  }

  @override
  List<Object?> get props => [
        id,
        email,
        name,
        phone,
        role,
        address,
        avatar,
        isActive,
        isAvailable,
        vehicleType,
        vehiclePlate,
      ];
}
