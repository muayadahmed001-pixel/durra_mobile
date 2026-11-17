import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleCubit extends Cubit<Locale> {
  static const String _prefKey = 'durra_app_locale_code';

  LocaleCubit() : super(const Locale('ar', 'SA')) {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_prefKey);
      if (code == 'en') {
        emit(const Locale('en', 'US'));
      } else {
        emit(const Locale('ar', 'SA'));
      }
    } catch (_) {
      emit(const Locale('ar', 'SA'));
    }
  }

  Future<void> toggleLocale() async {
    final nextLocale = state.languageCode == 'ar'
        ? const Locale('en', 'US')
        : const Locale('ar', 'SA');
    await setLocale(nextLocale);
  }

  Future<void> setLocale(Locale locale) async {
    emit(locale);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, locale.languageCode);
    } catch (_) {}
  }
}
