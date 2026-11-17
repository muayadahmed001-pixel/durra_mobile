import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategoryId = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String categoryId, String catName) {
    if (categoryId.contains('dairy') || catName.contains('ألبان')) return Icons.egg_alt_outlined;
    if (categoryId.contains('beverage') || catName.contains('مشروب')) return Icons.local_drink_outlined;
    if (categoryId.contains('bakery') || catName.contains('مخبوز')) return Icons.bakery_dining_outlined;
    if (categoryId.contains('grains') || catName.contains('أرز') || catName.contains('حبوب')) return Icons.rice_bowl_outlined;
    if (categoryId.contains('frozen') || catName.contains('مجمد')) return Icons.ac_unit_outlined;
    if (categoryId.contains('canned') || catName.contains('معلب')) return Icons.inventory_2_outlined;
    if (categoryId.contains('cleaning') || catName.contains('منظف')) return Icons.cleaning_services_outlined;
    return Icons.shopping_bag_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<AdminCubit, AdminState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: AppColors.destructive),
          );
          context.read<AdminCubit>().clearError();
        }
      },
      builder: (context, state) {
        final allProducts = state.products;
        final categories = state.categories;

        final inStockCount = allProducts.where((p) => p.stock > 10).length;
        final lowStockCount = allProducts.where((p) => p.stock > 0 && p.stock <= 10).length;
        final outOfStockCount = allProducts.where((p) => p.stock <= 0).length;

        final products = allProducts.where((p) {
          final matchesCat = _selectedCategoryId == 'ALL' || p.categoryId == _selectedCategoryId;
          final q = _searchQuery.trim().toLowerCase();
          final matchesQuery = q.isEmpty ||
              p.name.toLowerCase().contains(q) ||
              (p.barcode != null && p.barcode!.toLowerCase().contains(q)) ||
              (p.sku != null && p.sku!.toLowerCase().contains(q)) ||
              p.id.toLowerCase().contains(q);
          return matchesCat && matchesQuery;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة المخزون والمنتجات'),
            leading: Navigator.of(context).canPop()
                ? IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
          ),
          body: Column(
            children: [
              // Supermarket Inventory KPI Header
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [AppColors.cardShadow],
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildKpiItem('إجمالي الأصناف', '${allProducts.length}', AppColors.primary),
                    Container(width: 1, height: 26, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    _buildKpiItem('متوفر', '$inStockCount', const Color(0xFF059669)),
                    Container(width: 1, height: 26, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    _buildKpiItem('منخفض', '$lowStockCount', const Color(0xFFD97706)),
                    Container(width: 1, height: 26, color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    _buildKpiItem('نافذ', '$outOfStockCount', AppColors.destructive),
                  ],
                ),
              ),

              // Search Bar (Name, Barcode, or SKU)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'ابحث باسم الصنف أو كود الباركود (مثل 00066)...',
                      prefixIcon: const Icon(Iconsax.search_normal, color: AppColors.primary, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),

              // Supermarket Category Selector Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _buildCategoryChip('الكل (${allProducts.length})', 'ALL'),
                    ...categories.map((c) {
                      final count = allProducts.where((p) => p.categoryId == c.id).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildCategoryChip('${c.name} ($count)', c.id),
                      );
                    }),
                  ],
                ),
              ),

              // Products List
              Expanded(
                child: products.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.asset(
                                'assets/images/empty_search.jpg',
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text('لا توجد أصناف مطابقة للبحث أو القسم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            const Text('يمكنك إضافة منتج جديد بالضغط على الزر أدناه', style: TextStyle(color: AppColors.lightMutedText, fontSize: 11)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 140),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          return _buildProductRow(products[index], categories, isDark);
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showProductDialog(context, categories: categories),
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text(
              'إضافة صنف جديد',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKpiItem(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 10, color: AppColors.lightMutedText, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, String id) {
    final isSelected = _selectedCategoryId == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedCategoryId = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.lightBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.lightMutedText,
          ),
        ),
      ),
    );
  }

  Widget _buildProductRow(ProductModel product, List<CategoryModel> categories, bool isDark) {
    final cat = categories.where((c) => c.id == product.categoryId).firstOrNull;
    final catName = cat?.name ?? 'سوبرماركت';
    final icon = _getCategoryIcon(product.categoryId, catName);

    Color stockColor;
    String stockText;
    if (product.stock > 10) {
      stockColor = const Color(0xFF059669);
      stockText = 'متوفر (${product.stock})';
    } else if (product.stock > 0) {
      stockColor = const Color(0xFFD97706);
      stockText = 'منخفض (${product.stock})';
    } else {
      stockColor = AppColors.destructive;
      stockText = 'نافذ بالمخزون';
    }

    final code = product.barcode ?? product.sku ?? (product.id.length > 8 ? product.id.substring(0, 8) : product.id);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(
          color: product.isActive
              ? (isDark ? AppColors.darkBorder : AppColors.lightBorder)
              : AppColors.destructive.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Visual Icon / Image
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFE8F5EE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: product.image.isNotEmpty
                      ? (product.image.startsWith('assets/')
                          ? Image.asset(product.image, width: 52, height: 52, fit: BoxFit.cover)
                          : CachedNetworkImage(
                              imageUrl: product.image,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Icon(icon, color: AppColors.primary, size: 26),
                            ))
                      : Icon(icon, color: AppColors.primary, size: 26),
                ),
              ),
              const SizedBox(width: 12),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.3),
                    ),
                    const SizedBox(height: 5),

                    // Metadata badges (Code, Unit, Stock)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'كود: $code',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.lightMutedText),
                          ),
                        ),
                        if (product.unit != null && product.unit!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${product.unit}${product.weight != null ? " • ${product.weight}" : ""}',
                              style: const TextStyle(fontSize: 10, color: AppColors.lightMutedText),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: stockColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            stockText,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: stockColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Price & Old Price
                    Row(
                      children: [
                        Text(
                          '${product.price.toStringAsFixed(2)} ر.س',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.primaryDark : AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (product.oldPrice != null && product.oldPrice! > product.price) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${product.oldPrice!.toStringAsFixed(2)} ر.س',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.lightMutedText,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Activation Switch
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: product.isActive
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : AppColors.destructive.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      product.isActive ? 'متاح' : 'معطّل',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: product.isActive ? AppColors.primary : AppColors.destructive,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: product.isActive,
                    activeTrackColor: AppColors.primary,
                    onChanged: (val) {
                      context.read<AdminCubit>().toggleProductActive(product.id, val);
                    },
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 6),
          const Divider(height: 1),
          const SizedBox(height: 4),

          // Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  if (product.isFeatured)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.star_rounded, size: 12, color: Color(0xFFF59E0B)),
                          SizedBox(width: 3),
                          Text('مميز', style: TextStyle(fontSize: 10, color: Color(0xFFF59E0B), fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  if (product.isOnSale)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.local_offer_rounded, size: 12, color: AppColors.primary),
                          SizedBox(width: 3),
                          Text('تخفيض', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                ],
              ),

              Row(
                children: [
                  InkWell(
                    onTap: () => _showProductDialog(context, product: product, categories: categories),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFBFDBFE),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_outlined, size: 15, color: isDark ? AppColors.primaryDark : AppColors.primary),
                          const SizedBox(width: 5),
                          Text(
                            'تعديل الصنف',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.primaryDark : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _confirmDeleteProduct(context, product.id),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2D1B1B) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? const Color(0xFF5A2222) : const Color(0xFFFECACA),
                          width: 1,
                        ),
                      ),
                      child: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.destructive),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showProductDialog(BuildContext context, {ProductModel? product, required List<CategoryModel> categories}) {
    final nameCtrl = TextEditingController(text: product?.name ?? '');
    final codeCtrl = TextEditingController(text: product?.barcode ?? product?.sku ?? '');
    final priceCtrl = TextEditingController(text: product != null ? '${product.price}' : '');
    final oldPriceCtrl = TextEditingController(text: product?.oldPrice != null ? '${product!.oldPrice}' : '');
    final stockCtrl = TextEditingController(text: product != null ? '${product.stock}' : '10');
    final unitCtrl = TextEditingController(text: product?.unit ?? 'حبة');
    final weightCtrl = TextEditingController(text: product?.weight ?? '');
    final imageCtrl = TextEditingController(text: product?.image ?? '');
    String selectedCatId = product?.categoryId ?? (categories.isNotEmpty ? categories.first.id : '');
    bool isFeatured = product?.isFeatured ?? false;
    bool isOnSale = product?.isOnSale ?? false;
    bool isActive = product?.isActive ?? true;
    bool isSaving = false;
    bool isUploadingImage = false;

    final preset3DImages = [
      {'label': 'مخبوزات', 'path': 'assets/images/categories/bakery_3d.jpg'},
      {'label': 'ألبان', 'path': 'assets/images/categories/dairy_3d.jpg'},
      {'label': 'مشروبات', 'path': 'assets/images/categories/beverages_3d.jpg'},
      {'label': 'معلبات', 'path': 'assets/images/categories/canned_3d.jpg'},
      {'label': 'مجمدات', 'path': 'assets/images/categories/frozen_3d.jpg'},
      {'label': 'منظفات', 'path': 'assets/images/categories/cleaning_3d.jpg'},
      {'label': 'تموين', 'path': 'assets/images/categories/groceries_3d.jpg'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDState) {
            Future<void> pickAndUploadImage(ImageSource source) async {
              try {
                final adminCubit = context.read<AdminCubit>();
                final picker = ImagePicker();
                final picked = await picker.pickImage(source: source, imageQuality: 85);
                if (picked == null) return;

                setDState(() => isUploadingImage = true);
                final uploadedUrl = await adminCubit.uploadImage(picked.path);
                setDState(() {
                  isUploadingImage = false;
                  if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
                    imageCtrl.text = uploadedUrl;
                  }
                });

                if (uploadedUrl == null && sheetContext.mounted) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(content: Text('تعذر رفع الصورة، تأكد من اتصال السيرفر'), backgroundColor: AppColors.destructive),
                  );
                }
              } catch (e) {
                setDState(() => isUploadingImage = false);
              }
            }

            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.88,
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        product == null ? 'إضافة صنف جديد بالمخزون' : 'تعديل بيانات الصنف',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        // Image Preview & Selector
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E2838) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      color: isDark ? Colors.black26 : Colors.white,
                                      child: isUploadingImage
                                          ? const Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)))
                                          : (imageCtrl.text.trim().isNotEmpty
                                              ? (imageCtrl.text.trim().startsWith('assets/')
                                                  ? Image.asset(imageCtrl.text.trim(), fit: BoxFit.cover)
                                                  : CachedNetworkImage(
                                                      imageUrl: imageCtrl.text.trim(),
                                                      fit: BoxFit.cover,
                                                      errorWidget: (_, __, ___) => const Icon(Icons.image_not_supported_rounded),
                                                    ))
                                              : const Icon(Icons.add_photo_alternate_rounded, size: 32, color: AppColors.primary)),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('صورة الصنف الحقيقية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            ElevatedButton.icon(
                                              onPressed: isUploadingImage ? null : () => pickAndUploadImage(ImageSource.gallery),
                                              icon: const Icon(Icons.photo_library_rounded, size: 15),
                                              label: const Text('المعرض', style: TextStyle(fontSize: 12)),
                                              style: ElevatedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                                minimumSize: Size.zero,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            OutlinedButton.icon(
                                              onPressed: isUploadingImage ? null : () => pickAndUploadImage(ImageSource.camera),
                                              icon: const Icon(Icons.camera_alt_rounded, size: 14),
                                              label: const Text('الكاميرا', style: TextStyle(fontSize: 12)),
                                              style: OutlinedButton.styleFrom(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                                minimumSize: Size.zero,
                                              ),
                                            ),
                                            if (imageCtrl.text.isNotEmpty) ...[
                                              const SizedBox(width: 6),
                                              TextButton(
                                                onPressed: () => setDState(() => imageCtrl.clear()),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: AppColors.destructive,
                                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                                  minimumSize: Size.zero,
                                                ),
                                                child: const Text('حذف', style: TextStyle(fontSize: 11)),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Text('أو اختر أيقونة ثلاثية الأبعاد سريعة:', style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                              const SizedBox(height: 6),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: preset3DImages.map((preset) {
                                    final isSelected = imageCtrl.text == preset['path'];
                                    return Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: InkWell(
                                        onTap: () {
                                          setDState(() {
                                            imageCtrl.text = preset['path']!;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isSelected ? AppColors.primary : (isDark ? Colors.black38 : Colors.white),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isSelected ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(6),
                                                child: Image.asset(preset['path']!, width: 20, height: 20, fit: BoxFit.cover),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                preset['label']!,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.lightText),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(labelText: 'اسم الصنف بالكامل *'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'كود الصنف / الباركود',
                            hintText: 'مثال: 00066',
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (categories.isNotEmpty)
                          DropdownButtonFormField<String>(
                            initialValue: selectedCatId.isNotEmpty ? selectedCatId : null,
                            decoration: const InputDecoration(labelText: 'القسم *'),
                            items: categories.map((c) {
                              return DropdownMenuItem(value: c.id, child: Text(c.name));
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setDState(() => selectedCatId = val);
                            },
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: priceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'سعر البيع *',
                                  hintText: 'ر.س',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: oldPriceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'السعر السابق',
                                  hintText: 'قبل الخصم',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: stockCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'الكمية *',
                                  hintText: 'بالمخزون',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: unitCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'الوحدة',
                                  hintText: 'حبة، كرتون',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: weightCtrl,
                          decoration: const InputDecoration(labelText: 'الوزن أو الحجم (مثال: 10 كيلو، 500 جرام)'),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          title: const Text('متاح للبيع في التطبيق', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                          value: isActive,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) => setDState(() => isActive = val),
                        ),
                        SwitchListTile.adaptive(
                          title: const Text('منتج مميز بالرئيسية', style: TextStyle(fontSize: 13)),
                          value: isFeatured,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) => setDState(() => isFeatured = val),
                        ),
                        SwitchListTile.adaptive(
                          title: const Text('ضمن العروض والتخفيضات', style: TextStyle(fontSize: 13)),
                          value: isOnSale,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) => setDState(() => isOnSale = val),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: (isSaving || isUploadingImage)
                              ? null
                              : () async {
                                  if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty) return;
                                  final price = double.tryParse(priceCtrl.text) ?? 0.0;
                                  final oldPrice = double.tryParse(oldPriceCtrl.text);
                                  final stock = int.tryParse(stockCtrl.text) ?? 0;

                                  setDState(() => isSaving = true);
                                  final ok = await context.read<AdminCubit>().saveProduct(
                                        id: product?.id,
                                        name: nameCtrl.text.trim(),
                                        price: price,
                                        oldPrice: oldPrice,
                                        categoryId: selectedCatId,
                                        image: imageCtrl.text.trim().isNotEmpty ? imageCtrl.text.trim() : null,
                                        unit: unitCtrl.text.trim(),
                                        weight: weightCtrl.text.trim().isNotEmpty ? weightCtrl.text.trim() : null,
                                        barcode: codeCtrl.text.trim().isNotEmpty ? codeCtrl.text.trim() : null,
                                        sku: codeCtrl.text.trim().isNotEmpty ? codeCtrl.text.trim() : null,
                                        stock: stock,
                                        isFeatured: isFeatured,
                                        isActive: isActive,
                                        isOnSale: isOnSale,
                                      );
                                  setDState(() => isSaving = false);

                                  if (ok && sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم حفظ الصنف وتحديث بيانات المخزون بنجاح!'),
                                        backgroundColor: AppColors.primary,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('حفظ الصنف في المخزون', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteProduct(BuildContext context, String productId) {
    showDialog(
      context: context,
      builder: (dContext) => AlertDialog(
        title: const Text('حذف الصنف'),
        content: const Text('هل أنت متأكد من رغبتك في حذف هذا الصنف من المخزون؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dContext).pop(), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () async {
              Navigator.of(dContext).pop();
              await context.read<AdminCubit>().deleteProduct(productId);
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }
}
