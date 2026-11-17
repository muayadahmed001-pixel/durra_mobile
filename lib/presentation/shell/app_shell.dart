import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:badges/badges.dart' as badges;
import '../../core/theme/app_colors.dart';
import '../../data/models/user_model.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/cart/cart_cubit.dart';
import '../../logic/cart/cart_state.dart';
import '../customer/home/home_screen.dart';
import '../customer/cart/cart_screen.dart';
import '../customer/orders/orders_screen.dart';
import '../customer/profile/customer_profile_screen.dart';
import '../staff/staff_dashboard_screen.dart';
import '../driver/driver_dashboard_screen.dart';
import '../driver/driver_history_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_products_screen.dart';
import '../admin/admin_categories_screen.dart';
import '../admin/admin_users_screen.dart';
import '../admin/admin_profile_screen.dart';
import '../driver/driver_profile_screen.dart';
import '../staff/staff_profile_screen.dart';
import '../auth/login_screen.dart';

/// Main navigation shell that adapts based on user role.
/// Strict authentication gate: Guests are never permitted into the app without logging in.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, authState) {
        if (authState is Unauthenticated || authState is AuthFailure) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      },
      builder: (context, authState) {
        // Enforce login requirement: No browsing without authentication
        if (authState is! Authenticated) {
          return const LoginScreen();
        }

        final role = authState.user.role;

        return switch (role) {
          UserRole.staff => _StaffShell(
              currentIndex: _currentIndex,
              onIndexChanged: (i) => setState(() => _currentIndex = i),
            ),
          UserRole.driver => _DriverShell(
              currentIndex: _currentIndex,
              onIndexChanged: (i) => setState(() => _currentIndex = i),
            ),
          UserRole.admin => _AdminShell(
              currentIndex: _currentIndex,
              onIndexChanged: (i) => setState(() => _currentIndex = i),
            ),
          UserRole.customer => _CustomerShell(
              currentIndex: _currentIndex,
              onIndexChanged: (i) => setState(() => _currentIndex = i),
            ),
        };
      },
    );
  }
}

// ═══════════════════════════════════════════════════════
//  Customer Shell (Default)
// ═══════════════════════════════════════════════════════
class _CustomerShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const _CustomerShell({
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: const [
          HomeScreen(),
          OrdersScreen(),
          CartScreen(),
          CustomerProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          boxShadow: const [AppColors.navShadow],
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Iconsax.home_2,
                  label: 'الرئيسية',
                  isActive: currentIndex == 0,
                  onTap: () => onIndexChanged(0),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.receipt_1,
                  label: 'طلباتي',
                  isActive: currentIndex == 1,
                  onTap: () => onIndexChanged(1),
                  primary: primary,
                  isDark: isDark,
                ),
                BlocBuilder<CartCubit, CartState>(
                  builder: (context, cartState) {
                    return _NavItem(
                      icon: Iconsax.shopping_bag,
                      label: 'السلة',
                      isActive: currentIndex == 2,
                      onTap: () => onIndexChanged(2),
                      primary: primary,
                      isDark: isDark,
                      badgeCount: cartState.totalCount,
                    );
                  },
                ),
                _NavItem(
                  icon: Iconsax.profile_circle,
                  label: 'حسابي',
                  isActive: currentIndex == 3,
                  onTap: () => onIndexChanged(3),
                  primary: primary,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  Staff Shell
// ═══════════════════════════════════════════════════════
class _StaffShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const _StaffShell({
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex.clamp(0, 1),
        children: const [
          StaffDashboardScreen(),
          StaffProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          boxShadow: const [AppColors.navShadow],
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Iconsax.task_square,
                  label: 'الطلبات',
                  isActive: currentIndex == 0,
                  onTap: () => onIndexChanged(0),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.profile_circle,
                  label: 'حسابي',
                  isActive: currentIndex == 1,
                  onTap: () => onIndexChanged(1),
                  primary: primary,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  Driver Shell
// ═══════════════════════════════════════════════════════
class _DriverShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const _DriverShell({
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex.clamp(0, 2),
        children: const [
          DriverDashboardScreen(),
          DriverHistoryScreen(),
          DriverProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          boxShadow: const [AppColors.navShadow],
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Iconsax.truck_fast,
                  label: 'التوصيل',
                  isActive: currentIndex == 0,
                  onTap: () => onIndexChanged(0),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.clock,
                  label: 'السجل',
                  isActive: currentIndex == 1,
                  onTap: () => onIndexChanged(1),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.profile_circle,
                  label: 'حسابي',
                  isActive: currentIndex == 2,
                  onTap: () => onIndexChanged(2),
                  primary: primary,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  Admin Shell
// ═══════════════════════════════════════════════════════
class _AdminShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const _AdminShell({
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.primaryDark : AppColors.primary;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex.clamp(0, 4),
        children: const [
          AdminDashboardScreen(),
          AdminProductsScreen(),
          AdminCategoriesScreen(),
          AdminUsersScreen(),
          AdminProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          boxShadow: const [AppColors.navShadow],
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Iconsax.chart_2,
                  label: 'لوحة التحكم',
                  isActive: currentIndex == 0,
                  onTap: () => onIndexChanged(0),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.box,
                  label: 'المخزون',
                  isActive: currentIndex == 1,
                  onTap: () => onIndexChanged(1),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.category_2,
                  label: 'الأقسام',
                  isActive: currentIndex == 2,
                  onTap: () => onIndexChanged(2),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.profile_2user,
                  label: 'المستخدمين',
                  isActive: currentIndex == 3,
                  onTap: () => onIndexChanged(3),
                  primary: primary,
                  isDark: isDark,
                ),
                _NavItem(
                  icon: Iconsax.profile_circle,
                  label: 'حسابي',
                  isActive: currentIndex == 4,
                  onTap: () => onIndexChanged(4),
                  primary: primary,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
//  Custom Nav Item Widget
// ═══════════════════════════════════════════════════════
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final Color primary;
  final bool isDark;
  final int badgeCount;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.primary,
    required this.isDark,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final mutedColor = isDark ? AppColors.darkMutedText : AppColors.lightMutedText;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? primary.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badgeCount > 0)
              badges.Badge(
                badgeContent: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                badgeStyle: const badges.BadgeStyle(
                  badgeColor: AppColors.destructive,
                  padding: EdgeInsets.all(4),
                  elevation: 0,
                ),
                child: Icon(
                  icon,
                  color: isActive ? primary : mutedColor,
                  size: 24,
                ),
              )
            else
              Icon(
                icon,
                color: isActive ? primary : mutedColor,
                size: 24,
              ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? primary : mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
