import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/theme/theme_cubit.dart';
import 'driver_history_screen.dart';

/// Role-tailored Profile for Delivery Drivers
class DriverProfileScreen extends StatelessWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = context.watch<AuthBloc>().state;
    final user = authState is Authenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الملف الشخصي للمندوب', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // ── Driver Profile Header Card ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                    : [const Color(0xFF166534), const Color(0xFF15803D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [AppColors.cardShadow],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: const Icon(Iconsax.truck_fast, size: 36, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user?.name ?? 'مندوب التوصيل',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'كابتن درة أبحر',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.phone ?? '0500000000',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'مركبة التوصيل: ${user?.vehicleType ?? "سيارة"} • اللوحة: ${user?.vehiclePlate ?? "أ ب ج 1234"}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Delivery Operations Shortcuts ──
          _buildSectionHeader('سجل ومهام التوصيل', Iconsax.routing, isDark),
          const SizedBox(height: 8),
          _buildCard(
            isDark: isDark,
            children: [
              _buildTile(
                icon: Iconsax.clock,
                title: 'سجل الطلبات المسلمة والسابقة',
                subtitle: 'عرض تفاصيل كافة رحلات التوصيل التي أنجزتها',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DriverHistoryScreen()),
                  );
                },
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Settings & System ──
          _buildSectionHeader('المظهر والتطبيق', Iconsax.brush_1, isDark),
          const SizedBox(height: 8),
          _buildCard(
            isDark: isDark,
            children: [
              BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, mode) {
                  final isDarkActive = mode == ThemeMode.dark;
                  return SwitchListTile(
                    secondary: Icon(
                      isDarkActive ? Iconsax.moon : Iconsax.sun_1,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    title: const Text('الوضع الليلي (Dark Mode)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      isDarkActive ? 'مفعل حالياً' : 'معطل (الوضع النهاري)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
                      ),
                    ),
                    value: isDarkActive,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      context.read<ThemeCubit>().toggleTheme();
                    },
                  );
                },
              ),
              const Divider(height: 1),
              _buildTile(
                icon: Iconsax.info_circle,
                title: 'عن تطبيق الكابتن',
                subtitle: 'درة أبحر v1.0.0 • تطبيق المندوب الميداني',
                onTap: () => _showAboutDialog(context),
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── Logout ──
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.heavyImpact();
              context.read<AuthBloc>().add(LogoutRequested());
            },
            icon: const Icon(Iconsax.logout, size: 20),
            label: const Text('تسجيل الخروج من حساب الكابتن',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructive.withValues(alpha: 0.1),
              foregroundColor: AppColors.destructive,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.destructive.withValues(alpha: 0.3)),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white70 : AppColors.lightMutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required bool isDark, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: isDark ? AppColors.darkMutedText : AppColors.lightMutedText,
        ),
      ),
      trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Colors.grey),
      onTap: onTap,
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Iconsax.truck_fast, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('عن نظام كابتن درة أبحر', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تطبيق المندوب الميداني لتوصيل طلبات سوبرماركت ومخبز درة أبحر بأعلى سرعة وجودة.', style: TextStyle(fontSize: 13, height: 1.5)),
            SizedBox(height: 12),
            Text('الإصدار: v1.0.0 (رسمي) • تطبيق المندوب', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dContext).pop(), child: const Text('إغلاق')),
        ],
      ),
    );
  }
}
