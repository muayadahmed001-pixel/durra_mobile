import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:toastification/toastification.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';
import 'admin_products_screen.dart';
import 'admin_categories_screen.dart';
import 'admin_users_screen.dart';
import 'admin_coupons_screen.dart';
import 'admin_settings_screen.dart';
import '../staff/staff_order_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    context.read<AdminCubit>().fetchAllData();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        context.read<AdminCubit>().fetchAllData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final horizontalPad = Responsive.horizontalPadding(context);
    final kpiCols = Responsive.adminGridColumns(context);

    return BlocConsumer<AdminCubit, AdminState>(
      listener: (context, state) {
        if (state.error != null) {
          toastification.show(
            context: context,
            title: Text(state.error!),
            type: ToastificationType.error,
            autoCloseDuration: const Duration(seconds: 3),
            showProgressBar: true,
          );
          context.read<AdminCubit>().clearError();
        }
      },
      builder: (context, state) {
        final isOpen = state.settings.isStoreOpen;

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
                  child: const Icon(Iconsax.chart_2, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                const Text('لوحة الإدارة والتحكم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Iconsax.refresh, size: 20),
                tooltip: 'تحديث البيانات',
                onPressed: () => context.read<AdminCubit>().fetchAllData(),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => context.read<AdminCubit>().fetchAllData(),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Live Store Status Pill
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isOpen
                                ? (isDark ? const Color(0xFF132018) : const Color(0xFFE8F5EE))
                                : (isDark ? const Color(0xFF2A1515) : const Color(0xFFFEE2E2)),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isOpen ? AppColors.primary.withValues(alpha: 0.3) : AppColors.destructive.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isOpen ? Icons.check_circle_rounded : Icons.pause_circle_filled_rounded,
                                    color: isOpen ? AppColors.primary : AppColors.destructive,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isOpen ? 'المتجر مفتوح ويستقبل الطلبات حالياً' : 'المتجر مغلق مؤقتاً',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: isOpen ? AppColors.primary : AppColors.destructive,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(50, 24),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('تغيير', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // KPIs Grid (Responsive)
                        GridView.count(
                          crossAxisCount: kpiCols,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.5,
                          children: [
                            _buildKpiCard(
                              title: 'إجمالي المبيعات',
                              value: '${state.totalRevenue.toStringAsFixed(0)} ر.س',
                              icon: Iconsax.wallet_3,
                              color: AppColors.primary,
                              isDark: isDark,
                            ),
                            _buildKpiCard(
                              title: 'عدد الطلبات الكلي',
                              value: '${state.totalOrdersCount}',
                              icon: Iconsax.shopping_bag,
                              color: const Color(0xFF0284C7),
                              isDark: isDark,
                            ),
                            _buildKpiCard(
                              title: 'متوسط قيمة السلة',
                              value: '${state.averageOrderValue.toStringAsFixed(1)} ر.س',
                              icon: Iconsax.trend_up,
                              color: AppColors.purple,
                              isDark: isDark,
                            ),
                            _buildKpiCard(
                              title: 'أصناف المخزون',
                              value: '${state.products.length}',
                              icon: Iconsax.box,
                              color: AppColors.warning,
                              isDark: isDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Section Title: Dedicated Management Screens
                        const Text(
                          'بوابات الإدارة والتحكم',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 12),

                        // Management Grid: Dedicated screens
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.6,
                          children: [
                            _buildHubCard(
                              title: 'المخزون والمنتجات',
                              subtitle: '${state.products.length} صنف مسجل',
                              icon: Iconsax.box,
                              color: AppColors.primary,
                              bgColor: isDark ? const Color(0xFF162338) : AppColors.lightSecondary,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const AdminProductsScreen()),
                                );
                              },
                            ),
                            _buildHubCard(
                              title: 'أقسام وتصنيفات المتجر',
                              subtitle: '${state.categories.length} أقسام رئيسية',
                              icon: Iconsax.category,
                              color: const Color(0xFF0284C7),
                              bgColor: isDark ? const Color(0xFF152838) : const Color(0xFFEFF6FF),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const AdminCategoriesScreen()),
                                );
                              },
                            ),
                            _buildHubCard(
                              title: 'المستخدمين والسائقين',
                              subtitle: '${state.users.length} مستخدم وسائق',
                              icon: Iconsax.profile_2user,
                              color: const Color(0xFF7C3AED),
                              bgColor: isDark ? const Color(0xFF241C38) : const Color(0xFFF5F3FF),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
                                );
                              },
                            ),
                            _buildHubCard(
                              title: 'كوبونات وعروض الخصم',
                              subtitle: '${state.coupons.length} كود خصم نشط',
                              icon: Iconsax.ticket_discount,
                              color: const Color(0xFFD97706),
                              bgColor: isDark ? const Color(0xFF2A2215) : const Color(0xFFFFFBEB),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const AdminCouponsScreen()),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Store & Delivery Settings Full Width Card
                        _buildSettingsBannerCard(
                          isDark: isDark,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
                            );
                          },
                        ),
                        const SizedBox(height: 22),

                        // Order Status Breakdown
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [AppColors.cardShadow],
                            border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('توزيع حالات الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 16,
                                runSpacing: 8,
                                children: [
                                  _buildStatusLegend('جديد', state.pendingOrdersCount, AppColors.statusPending),
                                  _buildStatusLegend('تحضير', state.preparingOrdersCount, AppColors.statusPreparing),
                                  _buildStatusLegend('جاهز', state.readyOrdersCount, AppColors.statusReady),
                                  _buildStatusLegend('مكتمل', state.deliveredOrdersCount, AppColors.statusDelivered),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Recent Orders Feed
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('آخر الطلبات المسجلة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('${state.orders.length} طلب', style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText)),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (state.orders.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 36),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(18),
                                    child: Image.asset(
                                      'assets/images/empty_orders.jpg',
                                      width: 130,
                                      height: 130,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  const Text('لا توجد طلبات مسجلة بعد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  const SizedBox(height: 4),
                                  const Text('ستظهر كافة طلبات المتجر هنا لحظياً بمجرد إتمام الشراء', style: TextStyle(color: AppColors.lightMutedText, fontSize: 11)),
                                ],
                              ),
                            ),
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: state.orders.take(8).length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final order = state.orders[index];
                              final formattedTime = DateFormat('hh:mm a', 'ar').format(order.createdAt);

                              return InkWell(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => StaffOrderDetailScreen(order: order),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.darkCard : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: const [AppColors.cardShadow],
                                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: order.status.color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(Iconsax.receipt, color: order.status.color, size: 18),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(order.orderNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                            Text('${order.customerName} • $formattedTime', style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${order.total.toStringAsFixed(2)} ر.س',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13,
                                              color: isDark ? AppColors.primaryDark : AppColors.primary,
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                order.status.arabicLabel,
                                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: order.status.color),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(Icons.arrow_back_ios_new_rounded, size: 10, color: AppColors.lightMutedText),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHubCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsBannerCard({required bool isDark, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [AppColors.cardShadow],
          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Iconsax.setting_2, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('إعدادات المتجر ورسوم التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  SizedBox(height: 2),
                  Text('الحد الأدنى، حد التوصيل المجاني، أرقام التواصل وساعات العمل', style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                ],
              ),
            ),
            const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.lightMutedText),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: isDark ? Colors.white : AppColors.lightText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusLegend(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: $count',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
