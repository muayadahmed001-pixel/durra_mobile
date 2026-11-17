import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/settings_model.dart';
import '../../data/repositories/products_repository.dart';
import 'products_state.dart';

class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository productsRepository;

  ProductsCubit({required this.productsRepository}) : super(const ProductsState());

  Future<void> fetchInitialData() async {
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final results = await Future.wait([
        productsRepository.getProducts(),
        productsRepository.getCategories(),
        productsRepository.getSettings(),
      ]);

      final products = results[0] as List;
      final categories = results[1] as List;
      final settings = results[2] as StoreSettingsModel;

      emit(state.copyWith(
        products: products.cast(),
        categories: categories.cast(),
        settings: settings,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> selectCategory(String categoryId) async {
    emit(state.copyWith(activeCategoryId: categoryId));
    try {
      final prods = await productsRepository.getProducts(categoryId: categoryId, limit: 100);
      if (prods.isNotEmpty) {
        final existingIds = state.products.map((p) => p.id).toSet();
        final newProds = prods.where((p) => !existingIds.contains(p.id)).toList();
        if (newProds.isNotEmpty) {
          emit(state.copyWith(products: [...state.products, ...newProds]));
        }
      }
    } catch (_) {
      // In-memory filter handles fallback seamlessly
    }
  }

  Future<void> updateSearch(String query) async {
    emit(state.copyWith(searchQuery: query));
    final trimmed = query.trim();
    if (trimmed.length >= 2) {
      try {
        final searchResults = await productsRepository.getProducts(search: trimmed, limit: 100);
        if (searchResults.isNotEmpty) {
          final existingIds = state.products.map((p) => p.id).toSet();
          final newProds = searchResults.where((p) => !existingIds.contains(p.id)).toList();
          if (newProds.isNotEmpty) {
            emit(state.copyWith(products: [...state.products, ...newProds]));
          }
        }
      } catch (_) {
        // Local in-memory filter handles it
      }
    }
  }
}
