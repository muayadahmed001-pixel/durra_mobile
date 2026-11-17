import 'package:equatable/equatable.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/settings_model.dart';

class ProductsState extends Equatable {
  final List<ProductModel> products;
  final List<CategoryModel> categories;
  final StoreSettingsModel settings;
  final String activeCategoryId;
  final String searchQuery;
  final bool isLoading;
  final String? error;

  const ProductsState({
    this.products = const [],
    this.categories = const [],
    this.settings = const StoreSettingsModel(),
    this.activeCategoryId = 'all',
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });

  List<ProductModel> get filteredProducts {
    return products.filter((p) {
      final matchesCategory = activeCategoryId == 'all' || p.categoryId == activeCategoryId;
      final matchesSearch = searchQuery.isEmpty ||
          p.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          (p.nameEn != null && p.nameEn!.toLowerCase().contains(searchQuery.toLowerCase()));
      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<ProductModel> get saleProducts {
    return products.where((p) => p.isOnSale || (p.oldPrice != null && p.oldPrice! > p.price)).toList();
  }

  List<ProductModel> get featuredProducts {
    return products.where((p) => p.isFeatured).toList();
  }

  ProductsState copyWith({
    List<ProductModel>? products,
    List<CategoryModel>? categories,
    StoreSettingsModel? settings,
    String? activeCategoryId,
    String? searchQuery,
    bool? isLoading,
    String? error,
  }) {
    return ProductsState(
      products: products ?? this.products,
      categories: categories ?? this.categories,
      settings: settings ?? this.settings,
      activeCategoryId: activeCategoryId ?? this.activeCategoryId,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  @override
  List<Object?> get props => [products, categories, settings, activeCategoryId, searchQuery, isLoading, error];
}

extension ProductListFilter on List<ProductModel> {
  List<ProductModel> filter(bool Function(ProductModel) test) {
    return where(test).toList();
  }
}
