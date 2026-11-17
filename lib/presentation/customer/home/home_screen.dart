import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:badges/badges.dart' as badges;
import 'package:shimmer/shimmer.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/category_model.dart';
import '../../../logic/auth/auth_bloc.dart';
import '../../../logic/auth/auth_state.dart';
import '../../../logic/cart/cart_cubit.dart';
import '../../../logic/cart/cart_state.dart';
import '../../../logic/notifications/notifications_cubit.dart';
import '../../../logic/notifications/notifications_state.dart';
import '../../../logic/products/products_cubit.dart';
import '../../../logic/products/products_state.dart';
import '../../common_widgets/product_card.dart';
import '../checkout/checkout_screen.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/promotional_carousel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    context.read<ProductsCubit>().fetchInitialData();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final horizontalPad = Responsive.horizontalPadding(context);
    final gridColumns = Responsive.productGridColumns(context);
    final aspectRatio = Responsive.productAspectRatio(context);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => context.read<ProductsCubit>().fetchInitialData(),
          child: CustomScrollView(
            slivers: [
              // ─── 1. Header (Store Brand & Search) ────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(horizontalPad, 14, horizontalPad, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Store Logo & Address (Expanded to prevent overflow)
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(13),
                                    boxShadow: const [AppColors.elevatedShadow],
                                    border: Border.all(
                                      color: AppColors.primary.withValues(alpha: 0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.asset(
                                      'assets/images/durra_app_logo.png',
                                      width: 42,
                                      height: 42,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: AppColors.primary,
                                        child: const Icon(
                                          Iconsax.shop,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: BlocBuilder<ProductsCubit, ProductsState>(
                                    builder: (context, prodState) {
                                      final storeName = prodState.settings.storeName.isNotEmpty
                                          ? prodState.settings.storeName
                                          : AppConstants.storeName;
                                      final storeAddress = prodState.settings.storeAddress.isNotEmpty
                                          ? prodState.settings.storeAddress
                                          : 'أبحر الشمالية، جدة';
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            storeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: isDark ? AppColors.darkText : AppColors.lightText,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              const Icon(Iconsax.location, size: 11, color: AppColors.primary),
                                              const SizedBox(width: 3),
                                              Expanded(
                                                child: Text(
                                                  storeAddress,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 10.5, color: AppColors.lightMutedText),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),

                          // Header Actions (Notifications, Auth)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 1. Notifications Bell
                              BlocBuilder<NotificationsCubit, NotificationsState>(
                                builder: (context, notifState) {
                                  return IconButton(
                                    padding: const EdgeInsets.all(6),
                                    constraints: const BoxConstraints(),
                                    tooltip: 'مركز الإشعارات',
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const NotificationsScreen(),
                                        ),
                                      );
                                    },
                                    icon: badges.Badge(
                                      showBadge: notifState.unreadCount > 0,
                                      badgeContent: Text(
                                        notifState.unreadCount > 9
                                            ? '9+'
                                            : notifState.unreadCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      badgeStyle: badges.BadgeStyle(
                                        badgeColor: AppColors.error,
                                        padding: const EdgeInsets.all(4),
                                      ),
                                      child: const Icon(
                                        Iconsax.notification,
                                        color: AppColors.primary,
                                        size: 22,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 4),
                              BlocBuilder<AuthBloc, AuthState>(
                                builder: (context, authState) {
                              if (authState is Authenticated) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1D2235) : AppColors.lightSecondary,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Iconsax.user, size: 15, color: AppColors.primary),
                                      const SizedBox(width: 5),
                                      Text(
                                        authState.user.name.split(' ').first,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Search Field
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [AppColors.cardShadow],
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) {
                            _debounceTimer?.cancel();
                            _debounceTimer = Timer(const Duration(milliseconds: 300), () {
                              if (mounted) {
                                context.read<ProductsCubit>().updateSearch(val);
                              }
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'ابحث عن منتج، مخبوزات، ألبان، معلبات...',
                            prefixIcon: const Icon(Iconsax.search_normal_1, color: AppColors.primary, size: 20),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _debounceTimer?.cancel();
                                      _searchController.clear();
                                      context.read<ProductsCubit>().updateSearch('');
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ─── 2. Hero Promotional Carousel & Status ───────────
              BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, prodState) {
                  final settings = prodState.settings;

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 8),
                      child: Column(
                        children: [
                          if (!settings.isStoreOpen)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade900.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.amber.shade700.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Iconsax.info_circle, size: 20, color: Colors.amber.shade400),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      settings.storeBusyNotice,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber.shade300,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          PromotionalCarousel(
                            onCategorySelected: (catSlug) {
                              context.read<ProductsCubit>().selectCategory(catSlug);
                            },
                            onOffersSelected: () {
                              context.read<ProductsCubit>().selectCategory('');
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // ─── 3. Category Selector Chips ─────────────────────
              BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, state) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: SizedBox(
                        height: 44,
                        child: ListView.separated(
                          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                          scrollDirection: Axis.horizontal,
                          itemCount: state.categories.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              final isSelected = state.activeCategoryId == 'all';
                              return _buildCategoryChip(
                                label: 'الكل',
                                icon: Iconsax.category,
                                isSelected: isSelected,
                                onTap: () => context.read<ProductsCubit>().selectCategory('all'),
                              );
                            }
                            final cat = state.categories[index - 1];
                            final isSelected = state.activeCategoryId == cat.id;
                            return _buildCategoryChip(
                              label: cat.name,
                              emoji: cat.icon,
                              isSelected: isSelected,
                              onTap: () => context.read<ProductsCubit>().selectCategory(cat.id),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),

              // ─── 4. Flash Deals Section ─────────────────────────
              BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, state) {
                  final saleProducts = state.saleProducts;
                  if (saleProducts.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.discountBadge.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Iconsax.flash_1, size: 16, color: AppColors.discountBadge),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'عروض اليوم الحصرية',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.darkText : AppColors.lightText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 250,
                            child: ListView.separated(
                              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                              scrollDirection: Axis.horizontal,
                              itemCount: saleProducts.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                return SizedBox(
                                  width: 165,
                                  child: ProductCard(product: saleProducts[index]),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // ─── 5. Section Header ──────────────────────────────
              BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, state) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            state.activeCategoryId == 'all'
                                ? 'جميع المنتجات'
                                : _getCategoryName(state.categories, state.activeCategoryId),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.darkText : AppColors.lightText,
                            ),
                          ),
                          Text(
                            state.isLoading
                                ? 'جاري التحميل...'
                                : '${state.filteredProducts.length} منتج',
                            style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // ─── 6. Main Product Grid ───────────────────────────
              BlocBuilder<ProductsCubit, ProductsState>(
                builder: (context, state) {
                  if (state.isLoading && state.products.isEmpty) {
                    return SliverPadding(
                      padding: EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 100),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: gridColumns,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: aspectRatio,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildShimmerProductCard(isDark),
                          childCount: 6,
                        ),
                      ),
                    );
                  }

                  if (state.error != null && state.products.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Iconsax.wifi_square, size: 48, color: AppColors.error),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'تعذر الاتصال بسيرفر درة أبحر',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              state.error ?? 'يرجى التحقق من اتصال الإنترنت والمحاولة مرة أخرى',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.lightMutedText, fontSize: 13),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: () => context.read<ProductsCubit>().fetchInitialData(),
                              icon: const Icon(Iconsax.refresh, size: 18),
                              label: const Text('إعادة المحاولة'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final products = state.filteredProducts;

                  if (products.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                        child: Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: const [AppColors.cardShadow],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Image.asset(
                                  'assets/images/empty_search.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Iconsax.box_remove,
                                    size: 54,
                                    color: AppColors.lightMutedText.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'لا توجد منتجات تطابق بحثك حالياً',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'جرّب البحث باسم منتج آخر أو استكشف الأقسام الرئيسية',
                              style: TextStyle(color: AppColors.lightMutedText, fontSize: 13),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () {
                                _searchController.clear();
                                context.read<ProductsCubit>().updateSearch('');
                                context.read<ProductsCubit>().selectCategory('');
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('إعادة ضبط البحث والأقسام'),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.primary),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 100),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridColumns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: aspectRatio,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => ProductCard(
                          key: ValueKey(products[index].id),
                          product: products[index],
                        ),
                        childCount: products.length,
                        findChildIndexCallback: (Key key) {
                          if (key is ValueKey<String>) {
                            final index = products.indexWhere((p) => p.id == key.value);
                            return index >= 0 ? index : null;
                          }
                          return null;
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),

      // ─── Floating Cart Summary Banner ───────────────────
      bottomSheet: BlocBuilder<CartCubit, CartState>(
        builder: (context, cartState) {
          if (cartState.totalCount == 0) return const SizedBox.shrink();

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: const [AppColors.elevatedShadow],
              border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Iconsax.shopping_bag, color: AppColors.primary, size: 22),
                        Positioned(
                          top: -6,
                          right: -6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${cartState.totalCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'إجمالي السلة',
                          style: TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                        ),
                        Text(
                          '${cartState.subtotal.toStringAsFixed(cartState.subtotal.truncateToDouble() == cartState.subtotal ? 0 : 2)} ر.س',
                          style: TextStyle(
                            fontSize: 16,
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
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('إتمام الطلب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(width: 4),
                        Icon(Iconsax.arrow_left_2, size: 15),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    IconData? icon,
    String? emoji,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.lightBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: isSelected ? Colors.white : AppColors.lightMutedText),
              const SizedBox(width: 6),
            ] else if (emoji != null && emoji.isNotEmpty) ...[
              Text(emoji, style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.lightMutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerProductCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Shimmer.fromColors(
        baseColor: isDark ? const Color(0xFF1E2333) : const Color(0xFFE8EEF5),
        highlightColor: isDark ? const Color(0xFF282F45) : const Color(0xFFF5F8FC),
        child: Column(
          children: [
            Expanded(flex: 5, child: Container(color: Colors.white)),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 12, width: double.infinity, color: Colors.white),
                    const SizedBox(height: 6),
                    Container(height: 10, width: 80, color: Colors.white),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getCategoryName(List<CategoryModel> categories, String id) {
    final cat = categories.where((c) => c.id == id).firstOrNull;
    return cat?.name ?? 'المنتجات';
  }
}
