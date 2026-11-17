import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class CheckAuthStatus extends AuthEvent {}

class LoginRequested extends AuthEvent {
  final String emailOrPhone;
  final String password;

  const LoginRequested({
    required this.emailOrPhone,
    required this.password,
  });

  @override
  List<Object?> get props => [emailOrPhone, password];
}

class RegisterRequested extends AuthEvent {
  final String name;
  final String phone;
  final String email;
  final String password;
  final String? address;

  const RegisterRequested({
    required this.name,
    required this.phone,
    required this.email,
    required this.password,
    this.address,
  });

  @override
  List<Object?> get props => [name, phone, email, password, address];
}

class UpdateProfileRequested extends AuthEvent {
  final String id;
  final String name;
  final String phone;
  final String? address;
  final String? password;

  const UpdateProfileRequested({
    required this.id,
    required this.name,
    required this.phone,
    this.address,
    this.password,
  });

  @override
  List<Object?> get props => [id, name, phone, address, password];
}

class SendOtpRequested extends AuthEvent {
  final String email;
  final String? name;

  const SendOtpRequested({required this.email, this.name});

  @override
  List<Object?> get props => [email, name];
}

class VerifyOtpRequested extends AuthEvent {
  final String email;
  final String code;
  final String? name;
  final String? phone;

  const VerifyOtpRequested({
    required this.email,
    required this.code,
    this.name,
    this.phone,
  });

  @override
  List<Object?> get props => [email, code, name, phone];
}

class GoogleLoginRequested extends AuthEvent {
  final String? idToken;
  final String? email;
  final String? name;
  final String? avatar;
  final String? googleId;

  const GoogleLoginRequested({
    this.idToken,
    this.email,
    this.name,
    this.avatar,
    this.googleId,
  });

  @override
  List<Object?> get props => [idToken, email, name, avatar, googleId];
}

class LogoutRequested extends AuthEvent {}
