import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../logic/cart/cart_cubit.dart';
import '../../../logic/cart/cart_state.dart';
import '../../../logic/products/products_cubit.dart';
import '../../common_widgets/durra_network_image.dart';
import '../checkout/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktopOrTablet = !Responsive.isMobile(context);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Iconsax.shopping_bag, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'سلة المشتريات',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          BlocBuilder<CartCubit, CartState>(
            builder: (context, state) {
              if (state.items.isEmpty) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: () => _confirmClearCart(context),
                icon: const Icon(Iconsax.trash, size: 16, color: AppColors.destructive),
                label: const Text(
                  'تفريغ',
                  style: TextStyle(color: AppColors.destructive, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<CartCubit, CartState>(
        builder: (context, state) {
          if (state.items.isEmpty) {
            return _buildEmptyCart(context, isDark);
          }

          if (isDesktopOrTablet) {
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.horizontalPadding(context),
                    vertical: 20,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Items List (Expanded)
                      Expanded(
                        flex: 3,
                        child: ListView.separated(
                          itemCount: state.items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            return _buildCartItemTile(context, state.items[index], isDark);
                          },
                        ),
                      ),
                      const SizedBox(width: 24),
                      // Summary Side Card (Flex 2)
                      Expanded(
                        flex: 2,
                        child: _buildSummaryCard(context, state, isDark),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // Mobile View
          final settings = context.watch<ProductsCubit>().state.settings;
          return Column(
            children: [
              if (settings.freeDeliveryThreshold > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _buildFreeDeliveryBanner(context, state.subtotal, settings.freeDeliveryThreshold, isDark),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: state.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildCartItemTile(context, state.items[index], isDark);
                  },
                ),
              ),
              _buildMobileCheckoutBar(context, state, isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [AppColors.cardShadow],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/empty_cart.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    child: const Icon(
                      Iconsax.shopping_cart,
                      size: 52,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'سلة المشتريات فارغة',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'تصفح أقسام السوبرماركت والمخبوزات الطازجة وأضف ما تحتاجه إلى السلة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.lightMutedText, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItemTile(BuildContext context, CartItemModel item, bool isDark) {
    final product = item.product;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Row(
        children: [
          // Product Image
          SizedBox(
            width: 72,
            height: 72,
            child: DurraNetworkImage(
              imageUrl: product.image,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.circular(12),
              memCacheWidth: 200,
              memCacheHeight: 200,
            ),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${product.price.toStringAsFixed(2)} ر.س',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.primaryDark : AppColors.primary,
                      ),
                    ),
                    if (product.weight != null || product.unit != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '• ${product.weight ?? product.unit}',
                        style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Quantity Stepper
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1D2235) : AppColors.lightSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () {
                    context.read<CartCubit>().updateQuantity(product.id, item.quantity - 1);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      item.quantity == 1 ? Iconsax.trash : Iconsax.minus,
                      size: 15,
                      color: item.quantity == 1 ? AppColors.destructive : AppColors.primary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '${item.quantity}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    context.read<CartCubit>().updateQuantity(product.id, item.quantity + 1);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: const Icon(Iconsax.add, size: 15, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildFreeDeliveryBanner(BuildContext context, double subtotal, double threshold, bool isDark) {
    if (threshold <= 0) return const SizedBox.shrink();

    final isFree = subtotal >= threshold;
    final remaining = threshold - subtotal;
    final progress = (subtotal / threshold).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isFree
            ? AppColors.primary.withValues(alpha: 0.12)
            : (isDark ? const Color(0xFF1E2435) : const Color(0xFFF1F5F9)),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFree
              ? AppColors.primary.withValues(alpha: 0.35)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isFree ? Icons.check_circle_rounded : Iconsax.truck_fast,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isFree
                      ? 'مبروك! طلبك مؤهل للتوصيل المجاني'
                      : 'أضف بـ ${remaining.toStringAsFixed(2)} ر.س إضافية للحصول على توصيل مجاني!',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isFree ? AppColors.primary : (isDark ? AppColors.darkText : AppColors.lightText),
                  ),
                ),
              ),
            ],
          ),
          if (!isFree) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: isDark ? Colors.white10 : Colors.black12,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, CartState state, bool isDark) {
    final settings = context.watch<ProductsCubit>().state.settings;
    final isDeliveryFree = settings.isFreeDelivery(state.subtotal);
    final total = state.subtotal;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'ملخص الطلب',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('إجمالي المنتجات', style: TextStyle(color: AppColors.lightMutedText, fontSize: 13)),
              Text('${state.subtotal.toStringAsFixed(2)} ر.س', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('رسوم التوصيل (أبحر)', style: TextStyle(color: AppColors.lightMutedText, fontSize: 13)),
              Text(
                isDeliveryFree ? 'مجاناً' : 'يحددها المتجر',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDeliveryFree ? AppColors.primary : AppColors.lightMutedText,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المبلغ الكلي', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              Text(
                '${total.toStringAsFixed(2)} ر.س',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: isDark ? AppColors.primaryDark : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CheckoutScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('متابعة إتمام الطلب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                SizedBox(width: 8),
                Icon(Iconsax.arrow_left_2, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCheckoutBar(BuildContext context, CartState state, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [AppColors.navShadow],
        border: Border(
          top: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.totalCount} منتج في السلة',
                    style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                  ),
                  Text(
                    '${state.subtotal.toStringAsFixed(2)} ر.س',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isDark ? AppColors.primaryDark : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('إتمام الطلب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  SizedBox(width: 6),
                  Icon(Iconsax.arrow_left_2, size: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (dContext) => AlertDialog(
        title: const Text('تفريغ السلة'),
        content: const Text('هل أنت متأكد من حذف جميع المنتجات من سلة التسوق؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dContext).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dContext).pop();
              context.read<CartCubit>().clearCart();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            child: const Text('نعم، تفريغ'),
          ),
        ],
      ),
    );
  }
}
