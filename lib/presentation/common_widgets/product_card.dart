import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/product_model.dart';
import '../../logic/cart/cart_cubit.dart';
import '../../logic/cart/cart_state.dart';
import 'durra_network_image.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<CartCubit, CartState>(
      builder: (context, cartState) {
        final cartItemIndex =
            cartState.items.indexWhere((item) => item.product.id == product.id);
        final inCart = cartItemIndex >= 0;
        final cartQty = inCart ? cartState.items[cartItemIndex].quantity : 0;

        return InkWell(
          onTap: () => _showProductDetailsSheet(context, isDark, inCart, cartQty),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [AppColors.cardShadow],
              border: Border.all(
                color: inCart
                    ? (isDark ? AppColors.primaryDark : AppColors.primary).withValues(alpha: 0.5)
                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                width: inCart ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ─── Image Container with Badges ─────────────────
                Expanded(
                  flex: 5,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DurraNetworkImage(
                          imageUrl: product.image,
                          fit: BoxFit.cover,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                          fallbackAsset: _getCategoryFallback(product.categoryId),
                        ),
                      ),

                      // Discount Badge
                      if (product.isOnSale || (product.oldPrice != null && product.oldPrice! > product.price))
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.discountBadge,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x30EF4444),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.oldPrice != null
                                  ? 'خصم ${(((product.oldPrice! - product.price) / product.oldPrice!) * 100).round()}%'
                                  : 'عرض خاص',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      else if (product.badge != null && product.badge!.isNotEmpty)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              product.badge!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ─── Product Details ─────────────────────────────
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                height: 1.25,
                                color: isDark ? AppColors.darkText : AppColors.lightText,
                              ),
                            ),
                            if (product.weight != null || product.unit != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                product.weight ?? product.unit ?? '',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.lightMutedText,
                                ),
                              ),
                            ],
                          ],
                        ),

                        // Price & Add Button Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Price
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      product.price.toStringAsFixed(product.price.truncateToDouble() == product.price ? 0 : 2),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: isDark ? AppColors.primaryDark : AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Text(
                                      'ر.س',
                                      style: TextStyle(fontSize: 10, color: AppColors.lightMutedText),
                                    ),
                                  ],
                                ),
                                if (product.oldPrice != null && product.oldPrice! > product.price)
                                  Text(
                                    '${product.oldPrice!.toStringAsFixed(product.oldPrice!.truncateToDouble() == product.oldPrice ? 0 : 2)} ر.س',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      decoration: TextDecoration.lineThrough,
                                      color: AppColors.lightMutedText,
                                    ),
                                  ),
                              ],
                            ),

                            // Stepper or Add button
                            if (!inCart)
                              InkWell(
                                onTap: () {
                                  context.read<CartCubit>().addItem(product);
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Iconsax.add, size: 14, color: Colors.white),
                                      SizedBox(width: 2),
                                      Text(
                                        'أضف',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1D2235) : AppColors.lightSecondary,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.primary, width: 1.2),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () {
                                        context.read<CartCubit>().updateQuantity(product.id, cartQty - 1);
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(2),
                                        child: Icon(Iconsax.minus, size: 13, color: AppColors.primary),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 5),
                                      child: Text(
                                        '$cartQty',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        context.read<CartCubit>().updateQuantity(product.id, cartQty + 1);
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(2),
                                        child: Icon(Iconsax.add, size: 13, color: AppColors.primary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showProductDetailsSheet(BuildContext context, bool isDark, bool inCart, int cartQty) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bContext) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 1.6,
              child: DurraNetworkImage(
                imageUrl: product.image,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.circular(16),
                fallbackAsset: _getCategoryFallback(product.categoryId),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              product.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (product.weight != null || product.unit != null) ...[
              const SizedBox(height: 4),
              Text(
                'الوزن/الحجم: ${product.weight ?? product.unit}',
                style: const TextStyle(fontSize: 13, color: AppColors.lightMutedText),
              ),
            ],
            if (product.description != null && product.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                product.description!,
                style: const TextStyle(fontSize: 13, color: AppColors.lightMutedText, height: 1.5),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('السعر', style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                    Text(
                      '${product.price.toStringAsFixed(2)} ر.س',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? AppColors.primaryDark : AppColors.primary,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    context.read<CartCubit>().addItem(product);
                    Navigator.of(bContext).pop();
                  },
                  icon: const Icon(Iconsax.shopping_cart, size: 18),
                  label: const Text('إضافة إلى السلة'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  static String _getCategoryFallback(String categoryId) {
    final lower = categoryId.toLowerCase();
    if (lower.contains('bake') || lower.contains('مخبز')) {
      return 'assets/images/categories/bakery.jpg';
    }
    if (lower.contains('dair') || lower.contains('لبن') || lower.contains('جبن')) {
      return 'assets/images/categories/dairy.jpg';
    }
    if (lower.contains('bev') || lower.contains('عصير') || lower.contains('مشروب')) {
      return 'assets/images/categories/beverages.jpg';
    }
    if (lower.contains('can') || lower.contains('علب')) {
      return 'assets/images/categories/canned.jpg';
    }
    if (lower.contains('clean') || lower.contains('منظف')) {
      return 'assets/images/categories/cleaning.jpg';
    }
    if (lower.contains('froz') || lower.contains('مجمد')) {
      return 'assets/images/categories/frozen.jpg';
    }
    return 'assets/images/categories/groceries.jpg';
  }
}
