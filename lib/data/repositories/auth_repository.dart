import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiClient apiClient;

  AuthRepository({required this.apiClient});

  Future<UserModel> login({
    required String emailOrPhone,
    required String password,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/mobile-login',
        data: {
          'email': emailOrPhone.trim(),
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['token'] as String;
        final userJson = response.data['user'] as Map<String, dynamic>;
        final user = UserModel.fromJson(userJson);

        await apiClient.saveToken(token);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));

        return user;
      } else {
        throw Exception(response.data['error'] ?? 'فشل تسجيل الدخول');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        final errorMsg = e.response?.data is Map
            ? (e.response?.data['error'] ?? 'بيانات الدخول غير صحيحة')
            : 'بيانات الدخول غير صحيحة، يرجى التأكد من البريد/الهاتف وكلمة المرور';
        throw Exception(errorMsg);
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw Exception('انتهت مهلة الاتصال بالخادم، يرجى المحاولة مرة أخرى');
      }
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      if (serverMsg != null && serverMsg.isNotEmpty) {
        throw Exception(serverMsg);
      }

      final status = e.response?.statusCode != null ? 'HTTP ${e.response?.statusCode}' : 'فشل الاتصال';
      final errDetail = e.error != null ? '\nالسبب: ${e.error}' : '';
      throw Exception('تعذر الاتصال بالخادم [$status]: ${e.message ?? e.type.name}$errDetail\nالهدف: ${e.requestOptions.uri}');
    }
  }

  Future<UserModel> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    String? address,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/users',
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'password': password,
          if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
          'role': 'CUSTOMER',
        },
      );

      if (response.statusCode == 201) {
        // Automatically login after successful registration
        return await login(emailOrPhone: email.isNotEmpty ? email : phone, password: password);
      } else {
        throw Exception(response.data['error'] ?? 'فشل إنشاء الحساب');
      }
    } on DioException catch (e) {
      String? errorMsg;
      if (e.response?.data is Map) {
        final data = e.response!.data as Map;
        if (data['error'] != null) {
          errorMsg = data['error'].toString();
        } else if (data['message'] != null) {
          errorMsg = data['message'].toString();
        }
      }
      errorMsg ??= (e.response?.statusCode != null
          ? 'خطأ من الخادم (رمز ${e.response?.statusCode})'
          : 'تعذر الاتصال بالخادم، تحقق من الاتصال بالإنترنت');
      throw Exception(errorMsg);
    }
  }

  Future<UserModel> updateProfile({
    required String id,
    required String name,
    required String phone,
    String? address,
    String? password,
  }) async {
    try {
      final response = await apiClient.dio.put(
        '/api/users',
        data: {
          'id': id,
          'name': name.trim(),
          'phone': phone.trim(),
          if (address != null) 'address': address.trim(),
          if (password != null && password.isNotEmpty) 'password': password,
        },
      );

      if (response.statusCode == 200 && response.data is Map) {
        final user = UserModel.fromJson(response.data as Map<String, dynamic>);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));
        return user;
      } else {
        throw Exception(response.data['error'] ?? 'فشل تحديث البيانات');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data is Map
          ? (e.response?.data['error'] ?? 'فشل تحديث الملف الشخصي')
          : 'تعذر الاتصال بالخادم';
      throw Exception(errorMsg);
    }
  }

  Future<UserModel?> getCachedUser() async {
    final token = await apiClient.getToken();
    if (token == null || token.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString(AppConstants.userKey);
    if (userStr == null) return null;

    try {
      return UserModel.fromJson(jsonDecode(userStr));
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    await apiClient.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.userKey);
  }

  /// إرسال كود التحقق OTP إلى البريد الإلكتروني
  Future<String> sendEmailOtp({required String email, String? name, String? purpose}) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/send-otp',
        data: {
          'email': email.trim(),
          if (name != null) 'name': name.trim(),
          if (purpose != null) 'purpose': purpose,
        },
      );
      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['message'] as String? ?? 'تم إرسال رمز التحقق بنجاح';
      }
      throw Exception(response.data['error'] ?? 'فشل إرسال رمز التحقق');
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      throw Exception(serverMsg ?? 'تعذر إرسال رمز التحقق، يرجى المحاولة لاحقاً');
    }
  }

  /// التحقق من كود الـ OTP وتسجيل الدخول
  Future<UserModel> verifyEmailOtp({
    required String email,
    required String code,
    String? name,
    String? phone,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/verify-otp',
        data: {
          'email': email.trim(),
          'code': code.trim(),
          if (name != null) 'name': name.trim(),
          if (phone != null) 'phone': phone.trim(),
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['token'] as String;
        final userJson = response.data['user'] as Map<String, dynamic>;
        final user = UserModel.fromJson(userJson);

        await apiClient.saveToken(token);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));

        return user;
      }
      throw Exception(response.data['error'] ?? 'رمز التحقق غير صحيح');
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      throw Exception(serverMsg ?? 'فشل التحقق من الرمز');
    }
  }

  /// تسجيل الدخول عبر Google
  Future<Map<String, dynamic>> loginWithGoogle({
    String? idToken,
    String? email,
    String? name,
    String? avatar,
    String? googleId,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/google-login',
        data: {
          if (idToken != null) 'idToken': idToken,
          if (email != null) 'email': email.trim(),
          if (name != null) 'name': name.trim(),
          if (avatar != null) 'avatar': avatar,
          if (googleId != null) 'googleId': googleId,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final token = response.data['token'] as String;
        final userJson = response.data['user'] as Map<String, dynamic>;
        final user = UserModel.fromJson(userJson);
        final needPhone = response.data['needPhone'] == true;

        await apiClient.saveToken(token);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));

        return {
          'user': user,
          'needPhone': needPhone,
        };
      }
      throw Exception(response.data['error'] ?? 'فشل تسجيل الدخول عبر Google');
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      throw Exception(serverMsg ?? 'تعذر إتمام الدخول عبر Google');
    }
  }

  /// تحديث رقم الهاتف بعد تسجيل الدخول بجوجل
  Future<void> updatePhoneNumber(String phone) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/update-phone',
        data: {'phone': phone.trim()},
      );
      if (response.statusCode != 200 || response.data['success'] != true) {
        throw Exception(response.data['error'] ?? 'فشل حفظ رقم الهاتف');
      }
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      throw Exception(serverMsg ?? 'تعذر حفظ رقم الهاتف');
    }
  }

  /// إعادة تعيين كلمة المرور عبر كود التحقق
  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final response = await apiClient.dio.post(
        '/api/auth/reset-password',
        data: {
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        },
      );
      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['message'] as String? ?? 'تم تغيير كلمة المرور بنجاح';
      }
      throw Exception(response.data['error'] ?? 'فشل تغيير كلمة المرور');
    } on DioException catch (e) {
      final serverMsg = (e.response?.data is Map && e.response?.data['error'] != null)
          ? e.response?.data['error'].toString()
          : null;
      throw Exception(serverMsg ?? 'تعذر تغيير كلمة المرور');
    }
  }
}
