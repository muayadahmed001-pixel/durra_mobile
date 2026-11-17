import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_address_model.dart';

class SavedAddressesService {
  SavedAddressesService._();
  static final SavedAddressesService instance = SavedAddressesService._();

  static const String _storageKey = 'durra_saved_addresses_v1';

  Future<List<SavedAddressModel>> getAddresses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_storageKey);
      if (str == null || str.isEmpty) {
        return [];
      }
      final List decoded = jsonDecode(str);
      return decoded
          .map((e) => SavedAddressModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAddress(SavedAddressModel address) async {
    final list = await getAddresses();
    final index = list.indexWhere((a) => a.id == address.id);

    List<SavedAddressModel> updated;
    if (index >= 0) {
      updated = List.from(list)..[index] = address;
    } else {
      updated = List.from(list)..add(address);
    }

    if (address.isDefault || updated.length == 1) {
      updated = updated
          .map((a) => a.copyWith(isDefault: a.id == address.id))
          .toList();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(updated.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> deleteAddress(String id) async {
    final list = await getAddresses();
    final updated = list.where((a) => a.id != id).toList();
    if (updated.isNotEmpty && !updated.any((a) => a.isDefault)) {
      updated[0] = updated[0].copyWith(isDefault: true);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(updated.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> setDefaultAddress(String id) async {
    final list = await getAddresses();
    final updated = list.map((a) => a.copyWith(isDefault: a.id == id)).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(updated.map((a) => a.toJson()).toList()),
    );
  }
}
