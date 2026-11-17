import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/theme/theme_cubit.dart';
import 'admin_settings_screen.dart';

/// Role-tailored Profile & Operations Hub for Administrators
class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  void _showChangePasswordDialog(BuildContext context) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'تغيير كلمة المرور الخاصة بالإدارة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: currentPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور الحالية',
                      prefixIcon: Icon(Iconsax.lock),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور الجديدة',
                      prefixIcon: Icon(Iconsax.key),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'تأكيد كلمة المرور الجديدة',
                      prefixIcon: Icon(Iconsax.key),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final current = currentPassCtrl.text.trim();
                            final newP = newPassCtrl.text.trim();
                            final conf = confirmPassCtrl.text.trim();
                            if (current.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('يرجى إدخال كلمة المرور الحالية')),
                              );
                              return;
                            }
                            if (newP.length < 6) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('كلمة المرور يجب أن لا تقل عن 6 أحرف')),
                              );
                              return;
                            }
                            if (newP != conf) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('كلمات المرور الجديدة غير متطابقة')),
                              );
                              return;
                            }
                            setSheetState(() => isSubmitting = true);
                            final authState = context.read<AuthBloc>().state;
                            if (authState is Authenticated) {
                              final ok = await context.read<AdminCubit>().updateUser(
                                    id: authState.user.id,
                                    password: newP,
                                  );
                              if (context.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'تم تغيير كلمة المرور بنجاح'
                                        : 'تعذر تغيير كلمة المرور، حاول مجدداً'),
                                    backgroundColor: ok ? AppColors.success : AppColors.destructive,
                                  ),
                                );
                              }
                            }
                          },
                    child: isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('حفظ كلمة المرور الجديدة'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = context.watch<AuthBloc>().state;
    final user = authState is Authenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حساب الإدارة والتحكم', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Iconsax.refresh, size: 20),
            tooltip: 'تحديث البيانات',
            onPressed: () {
              HapticFeedback.lightImpact();
              context.read<AdminCubit>().fetchAllData();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // ── Admin Profile Header ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                    : [AppColors.primary, const Color(0xFF0E7A4E)],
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
                  child: const Icon(Iconsax.shield_security, size: 38, color: Colors.white),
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
                              user?.name ?? 'مدير النظام',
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
                              color: AppColors.accentGold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'مدير عام',
                              style: TextStyle(
                                color: Color(0xFF5A3E00),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.phone ?? user?.email ?? 'لوحة الإدارة المركزية',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'كامل الصلاحيات التشغيلية والإدارية والمالية',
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

          // ── Store Operations & Delivery Management ──
          _buildSectionHeader('إعدادات المتجر والتوصيل', Iconsax.setting_4, isDark),
          const SizedBox(height: 8),
          _buildCard(
            isDark: isDark,
            children: [
              _buildTile(
                icon: Iconsax.shop,
                title: 'إعدادات المتجر وساعات العمل',
                subtitle: 'رسوم التوصيل، حد الطلب الأدنى، والتوصيل المجاني',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
                  );
                },
                isDark: isDark,
              ),
              const Divider(height: 1),
              _buildTile(
                icon: Iconsax.shield_tick,
                title: 'تغيير كلمة المرور',
                subtitle: 'تحديث كلمة سر حساب الأدمن بشكل آمن',
                onTap: () => _showChangePasswordDialog(context),
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── App Appearance & System ──
          _buildSectionHeader('المظهر والنظام', Iconsax.brush_1, isDark),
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
                title: 'عن النظام والإصدار',
                subtitle: 'درة أبحر v3.1.0 • بيئة الإنتاج السحابية',
                onTap: () => _showAboutDialog(context),
                isDark: isDark,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── Logout Button ──
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.heavyImpact();
              context.read<AuthBloc>().add(LogoutRequested());
            },
            icon: const Icon(Iconsax.logout, size: 20),
            label: const Text('تسجيل الخروج من لوحة الإدارة',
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
            Icon(Iconsax.shield_security, color: AppColors.primary, size: 22),
            SizedBox(width: 8),
            Text('عن نظام درة أبحر المركزى', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('سوبرماركت ومخبز درة أبحر — النظام السحابي الموحد للإدارة والتوصيل والمخزون.', style: TextStyle(fontSize: 13, height: 1.5)),
            SizedBox(height: 12),
            Text('الإصدار: v3.1.0 الإنتاجي', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
            Text('الفرع: أبحر الشمالية، جدة', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dContext).pop(), child: const Text('إغلاق')),
        ],
      ),
    );
  }
}
