import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/category_model.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';

class AdminCategoriesScreen extends StatelessWidget {
  const AdminCategoriesScreen({super.key});

  IconData _getCategoryIcon(String catName) {
    if (catName.contains('ألبان') || catName.contains('أجبان')) return Icons.egg_alt_outlined;
    if (catName.contains('مشروب') || catName.contains('عصير') || catName.contains('ماء')) return Icons.local_drink_outlined;
    if (catName.contains('مخبوز') || catName.contains('حلوي')) return Icons.bakery_dining_outlined;
    if (catName.contains('أرز') || catName.contains('حبوب') || catName.contains('مكرون')) return Icons.rice_bowl_outlined;
    if (catName.contains('مجمد') || catName.contains('لحم') || catName.contains('دجاج')) return Icons.ac_unit_outlined;
    if (catName.contains('معلب') || catName.contains('زيت')) return Icons.inventory_2_outlined;
    if (catName.contains('منظف') || catName.contains('عناية')) return Icons.cleaning_services_outlined;
    return Icons.category_rounded;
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
        final categories = state.categories;
        final products = state.products;

        return Scaffold(
          appBar: AppBar(
            title: const Text('أقسام وتصنيفات السوبرماركت'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: categories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/images/empty_orders.jpg',
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('لا توجد أقسام مسجلة حالياً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      const Text('اضغط على "إضافة قسم جديد" لإنشاء قسم جديد', style: TextStyle(color: AppColors.lightMutedText, fontSize: 11)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final catProdCount = products.where((p) => p.categoryId == cat.id).length;
                    return _buildCategoryCard(context, cat, catProdCount, isDark);
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCategoryDialog(context),
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('إضافة قسم جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard(BuildContext context, CategoryModel category, int productCount, bool isDark) {
    final icon = _getCategoryIcon(category.name);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: (category.image != null && category.image!.trim().isNotEmpty)
                        ? (category.image!.trim().startsWith('assets/')
                            ? Image.asset(category.image!.trim(), width: 52, height: 52, fit: BoxFit.cover)
                            : CachedNetworkImage(
                                imageUrl: category.image!.trim(),
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Icon(icon, color: AppColors.primary, size: 26),
                              ))
                        : Icon(icon, color: AppColors.primary, size: 26),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$productCount صنف في هذا القسم',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.lightMutedText),
                      ),
                      if (category.description != null && category.description!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            category.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => _showCategoryDialog(context, category: category),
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
                      Icon(Iconsax.edit, size: 15, color: isDark ? AppColors.primaryDark : AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        'تعديل',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.primaryDark : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => _confirmDeleteCategory(context, category.id),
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
                  child: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.destructive),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showCategoryDialog(BuildContext context, {CategoryModel? category}) {
    final nameCtrl = TextEditingController(text: category?.name ?? '');
    final descCtrl = TextEditingController(text: category?.description ?? '');
    String? selectedImageUrl = category?.image;
    bool isUploadingImage = false;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dContext) {
        return StatefulBuilder(
          builder: (context, setDState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;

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
                    selectedImageUrl = uploadedUrl;
                  }
                });

                if (uploadedUrl == null && dContext.mounted) {
                  ScaffoldMessenger.of(dContext).showSnackBar(
                    const SnackBar(content: Text('تعذر رفع الصورة، تأكد من اتصال الإنترنت'), backgroundColor: AppColors.destructive),
                  );
                }
              } catch (e) {
                setDState(() => isUploadingImage = false);
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: Text(
                category == null ? 'إضافة قسم جديد' : 'تعديل بيانات القسم',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // واجهة القسم (صورة القسم)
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
                          const Text('واجهة القسم (الصورة)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  color: isDark ? Colors.black26 : Colors.white,
                                  child: isUploadingImage
                                      ? const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)))
                                      : (selectedImageUrl != null && selectedImageUrl!.trim().isNotEmpty
                                          ? (selectedImageUrl!.trim().startsWith('assets/')
                                              ? Image.asset(selectedImageUrl!.trim(), fit: BoxFit.cover)
                                              : CachedNetworkImage(
                                                  imageUrl: selectedImageUrl!.trim(),
                                                  fit: BoxFit.cover,
                                                  errorWidget: (_, __, ___) => const Icon(Icons.image_not_supported_rounded),
                                                ))
                                          : const Icon(Icons.category_rounded, size: 30, color: AppColors.primary)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: isUploadingImage ? null : () => pickAndUploadImage(ImageSource.gallery),
                                      icon: const Icon(Icons.photo_library_rounded, size: 16),
                                      label: const Text('رفع من المعرض', style: TextStyle(fontSize: 12)),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        minimumSize: Size.zero,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: isUploadingImage ? null : () => pickAndUploadImage(ImageSource.camera),
                                          icon: const Icon(Icons.camera_alt_rounded, size: 14),
                                          label: const Text('كاميرا', style: TextStyle(fontSize: 11)),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                            minimumSize: Size.zero,
                                          ),
                                        ),
                                        if (selectedImageUrl != null && selectedImageUrl!.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          TextButton(
                                            onPressed: () => setDState(() => selectedImageUrl = null),
                                            style: TextButton.styleFrom(
                                              foregroundColor: AppColors.destructive,
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                              minimumSize: Size.zero,
                                            ),
                                            child: const Text('إزالة', style: TextStyle(fontSize: 11)),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'اسم القسم * (مثل: الألبان والأجبان)'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descCtrl,
                      decoration: const InputDecoration(labelText: 'وصف القسم (اختياري)'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dContext).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: (isSaving || isUploadingImage)
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          setDState(() => isSaving = true);
                          final ok = await context.read<AdminCubit>().saveCategory(
                                id: category?.id,
                                name: nameCtrl.text.trim(),
                                description: descCtrl.text.trim(),
                                image: selectedImageUrl,
                              );
                          setDState(() => isSaving = false);
                          if (ok && dContext.mounted) {
                            Navigator.of(dContext).pop();
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('حفظ القسم'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteCategory(BuildContext context, String categoryId) {
    showDialog(
      context: context,
      builder: (dContext) => AlertDialog(
        title: const Text('حذف القسم'),
        content: const Text('هل أنت متأكد من رغبتك في حذف هذا القسم؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dContext).pop(), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () async {
              Navigator.of(dContext).pop();
              await context.read<AdminCubit>().deleteCategory(categoryId);
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }
}
