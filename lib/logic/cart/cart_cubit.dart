import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/product_model.dart';
import 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  CartCubit() : super(const CartState()) {
    loadCartFromStorage();
  }

  Future<void> loadCartFromStorage() async {
    emit(state.copyWith(isLoading: true));
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartStr = prefs.getString(AppConstants.cartKey);
      if (cartStr != null && cartStr.isNotEmpty) {
        final List decoded = jsonDecode(cartStr);
        final items = decoded.map((e) => CartItemModel.fromJson(e as Map<String, dynamic>)).toList();
        emit(state.copyWith(items: items, isLoading: false));
        return;
      }
    } catch (_) {}
    emit(state.copyWith(isLoading: false));
  }

  Future<void> _saveCartToStorage(List<CartItemModel> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await prefs.setString(AppConstants.cartKey, encoded);
    } catch (_) {}
  }

  void addItem(ProductModel product, {int quantity = 1}) {
    final currentItems = List<CartItemModel>.from(state.items);
    final index = currentItems.indexWhere((item) => item.product.id == product.id);

    if (index >= 0) {
      final existing = currentItems[index];
      currentItems[index] = existing.copyWith(quantity: existing.quantity + quantity);
    } else {
      currentItems.add(CartItemModel(product: product, quantity: quantity));
    }

    emit(state.copyWith(items: currentItems));
    _saveCartToStorage(currentItems);
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    final currentItems = List<CartItemModel>.from(state.items);
    final index = currentItems.indexWhere((item) => item.product.id == productId);

    if (index >= 0) {
      currentItems[index] = currentItems[index].copyWith(quantity: quantity);
      emit(state.copyWith(items: currentItems));
      _saveCartToStorage(currentItems);
    }
  }

  void removeItem(String productId) {
    final currentItems = List<CartItemModel>.from(state.items)
      ..removeWhere((item) => item.product.id == productId);
    emit(state.copyWith(items: currentItems));
    _saveCartToStorage(currentItems);
  }

  void clearCart() {
    emit(state.copyWith(items: []));
    _saveCartToStorage([]);
  }
}
