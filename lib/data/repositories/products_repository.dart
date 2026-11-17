import '../../core/network/api_client.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/settings_model.dart';

class ProductsRepository {
  final ApiClient apiClient;

  ProductsRepository({required this.apiClient});

  Future<List<ProductModel>> getProducts({String? categoryId, String? search, int limit = 250}) async {
    try {
      final queryParams = <String, dynamic>{
        'limit': limit,
      };
      if (categoryId != null && categoryId != 'all') {
        queryParams['categoryId'] = categoryId;
      }
      if (search != null && search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      final response = await apiClient.dio.get(
        '/api/products',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data is List) {
        final list = response.data as List;
        return list
            .map((item) => ProductModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return <ProductModel>[];
    } catch (e) {
      throw Exception('تعذر تحميل المنتجات من السيرفر: $e');
    }
  }

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await apiClient.dio.get('/api/categories');
      if (response.statusCode == 200 && response.data is List) {
        final list = response.data as List;
        return list
            .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return <CategoryModel>[];
    } catch (e) {
      throw Exception('تعذر تحميل أقسام السوبرماركت من السيرفر: $e');
    }
  }

  Future<StoreSettingsModel> getSettings() async {
    try {
      final response = await apiClient.dio.get('/api/settings');
      if (response.statusCode == 200 && response.data is Map) {
        return StoreSettingsModel.fromJson(response.data as Map<String, dynamic>);
      }
      return const StoreSettingsModel();
    } catch (e) {
      return const StoreSettingsModel();
    }
  }
}
