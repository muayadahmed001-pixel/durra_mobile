import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:toastification/toastification.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/network/api_client.dart';
import '../../../data/models/user_model.dart';
import '../../../logic/auth/auth_bloc.dart';
import '../../../logic/auth/auth_event.dart';
import '../../../logic/auth/auth_state.dart';
import '../../auth/login_screen.dart';
import '../../common_widgets/durra_logo.dart';
import '../address/saved_addresses_screen.dart';
import '../orders/orders_screen.dart';
import '../notifications/notifications_screen.dart';
import '../../../logic/notifications/notifications_cubit.dart';
import '../../../logic/notifications/notifications_state.dart';
import '../../../logic/products/products_cubit.dart';
import '../../../logic/products/products_state.dart';
import '../../../logic/theme/theme_cubit.dart';
import '../../../logic/locale/locale_cubit.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _nameController.text = authState.user.name;
      _phoneController.text = authState.user.phone;
      _addressController.text = authState.user.address ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final horizontalPad = Responsive.horizontalPadding(context);

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Authenticated) {
          _nameController.text = state.user.name;
          _phoneController.text = state.user.phone;
          _addressController.text = state.user.address ?? '';
        }
      },
      builder: (context, state) {
        if (state is! Authenticated) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
            appBar: AppBar(title: const Text('الملف الشخصي')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DurraLogo(
                      size: 88,
                      showText: false,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'أنت تتصفح كزائر',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'سجّل دخولك للوصول إلى بيانات حسابك ومتابعة طلباتك وعناوين التوصيل.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.lightMutedText, fontSize: 13, height: 1.5),
                    ),
                    const SizedBox(height: 26),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      icon: const Icon(Iconsax.login, size: 18),
                      label: const Text('تسجيل الدخول / إنشاء حساب'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final user = state.user;
        final isLoading = state is AuthLoading;

        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
          appBar: AppBar(
            title: const Text('الملف الشخصي'),
            actions: [
              IconButton(
                icon: Icon(_isEditing ? Iconsax.close_circle : Iconsax.edit_2, size: 20),
                tooltip: _isEditing ? 'إلغاء التعديل' : 'تعديل البيانات',
                onPressed: () {
                  setState(() => _isEditing = !_isEditing);
                },
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: Responsive.maxContentWidth(context)),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // User Header Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [AppColors.cardShadow],
                          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                boxShadow: const [AppColors.elevatedShadow],
                              ),
                              child: Center(
                                child: Text(
                                  user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkText : AppColors.lightText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _getRoleLabel(user.role),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Edit Profile Form
                      if (_isEditing) ...[
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [AppColors.cardShadow],
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'تعديل البيانات الأساسية',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'الاسم الكامل',
                                  prefixIcon: Icon(Iconsax.user, size: 18),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.right,
                                decoration: const InputDecoration(
                                  labelText: 'رقم الهاتف',
                                  prefixIcon: Icon(Iconsax.call, size: 18),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _addressController,
                                decoration: const InputDecoration(
                                  labelText: 'عنوان التوصيل في أبحر',
                                  prefixIcon: Icon(Iconsax.location, size: 18),
                                ),
                              ),
                              const SizedBox(height: 18),
                              ElevatedButton(
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        context.read<AuthBloc>().add(
                                              UpdateProfileRequested(
                                                id: user.id,
                                                name: _nameController.text,
                                                phone: _phoneController.text,
                                                address: _addressController.text,
                                              ),
                                            );
                                        setState(() => _isEditing = false);
                                        toastification.show(
                                          context: context,
                                          title: const Text('تم تحديث البيانات بنجاح!'),
                                          type: ToastificationType.success,
                                          style: ToastificationStyle.flat,
                                          autoCloseDuration: const Duration(seconds: 3),
                                        );
                                      },
                                child: isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                      )
                                    : const Text('حفظ التعديلات'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Shortcuts & Settings Menu
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [AppColors.cardShadow],
                          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                        ),
                        child: Column(
                          children: [
                            _buildMenuTile(
                              icon: Iconsax.receipt_item,
                              title: 'طلباتي السابقة والجارية',
                              subtitle: 'متابعة وتتبع طلباتك واستعراض الفواتير',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                                );
                              },
                              isDark: isDark,
                            ),
                            const Divider(height: 1),
                            _buildMenuTile(
                              icon: Iconsax.notification,
                              title: 'مركز الإشعارات والتنبيهات',
                              subtitle: 'إشعارات الطلبات وتحديثات العروض الفورية',
                              trailing: BlocBuilder<NotificationsCubit, NotificationsState>(
                                builder: (context, notifState) {
                                  if (notifState.unreadCount == 0) {
                                    return const Icon(Icons.arrow_back_ios_new_rounded,
                                        size: 14, color: AppColors.lightMutedText);
                                  }
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${notifState.unreadCount} جديد',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const NotificationsScreen(),
                                  ),
                                );
                              },
                              isDark: isDark,
                            ),
                            const Divider(height: 1),
                            _buildMenuTile(
                              icon: Iconsax.lock,
                              title: 'تغيير كلمة المرور',
                              subtitle: 'تحديث كلمة المرور الخاصة بحسابك',
                              onTap: () => _showChangePasswordDialog(context, user.id),
                              isDark: isDark,
                            ),
                            const Divider(height: 1),
                            _buildMenuTile(
                              icon: Iconsax.location,
                              title: 'عناوين التوصيل المحفوظة',
                              subtitle: 'إدارة وتحديد عناوين المنزل والعمل عبر الخريطة',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const SavedAddressesScreen()),
                                );
                              },
                              isDark: isDark,
                            ),
                            const Divider(height: 1),
                            _buildMenuTile(
                              icon: isDark ? Iconsax.sun_1 : Iconsax.moon,
                              title: 'المظهر والثيم',
                              subtitle: isDark ? 'الوضع الليلي مفعّل (انقر للتبديل للنهاري)' : 'الوضع النهاري مفعّل (انقر للتبديل لليلي)',
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.amber.withValues(alpha: 0.15) : AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isDark ? 'الوضع الداكن' : 'الوضع الفاتح',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.amber : AppColors.primary,
                                  ),
                                ),
                              ),
                              onTap: () => _showThemeDialog(context),
                              isDark: isDark,
                            ),
                            const Divider(height: 1),
                            BlocBuilder<LocaleCubit, Locale>(
                              builder: (context, currentLocale) {
                                final isArabic = currentLocale.languageCode == 'ar';
                                return _buildMenuTile(
                                  icon: Iconsax.global,
                                  title: isArabic ? 'لغة التطبيق' : 'App Language',
                                  subtitle: isArabic ? 'العربية (انقر للتغيير)' : 'English (Click to change)',
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isArabic ? 'العربية' : 'English',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  onTap: () => _showLanguageDialog(context),
                                  isDark: isDark,
                                );
                              },
                            ),
                            const Divider(height: 1),
                            BlocBuilder<ProductsCubit, ProductsState>(
                              builder: (context, prodState) {
                                final settings = prodState.settings;
                                final storePhone = settings.storePhone.isNotEmpty ? settings.storePhone : '0500000000';
                                final rawWhatsapp = settings.whatsappNumber.isNotEmpty ? settings.whatsappNumber : '+966500000000';
                                final cleanWhatsapp = rawWhatsapp.replaceAll(RegExp(r'[^0-9]'), '');
                                final storeName = settings.storeName.isNotEmpty ? settings.storeName : 'أسواق ومخابز درة ابحر';

                                return Column(
                                  children: [
                                    _buildMenuTile(
                                      icon: Iconsax.messages_2,
                                      title: 'خدمة العملاء عبر واتساب',
                                      subtitle: 'محادثة فورية مباشرة مع $storeName ($rawWhatsapp)',
                                      trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: Colors.green),
                                      onTap: () async {
                                        final msg = 'السلام عليكم ورحمة الله، أتواصل معكم بخصوص تطبيق $storeName';
                                        final url = Uri.parse('https://wa.me/$cleanWhatsapp?text=${Uri.encodeComponent(msg)}');
                                        if (await canLaunchUrl(url)) {
                                          await launchUrl(url, mode: LaunchMode.externalApplication);
                                        }
                                      },
                                      isDark: isDark,
                                    ),
                                    const Divider(height: 1),
                                    _buildMenuTile(
                                      icon: Iconsax.call,
                                      title: 'الاتصال الهاتفي المباشر',
                                      subtitle: 'اتصال بخدمة العملاء والمبيعات: $storePhone',
                                      trailing: const Icon(Icons.phone_rounded, size: 16, color: AppColors.primary),
                                      onTap: () async {
                                        final url = Uri.parse('tel:$storePhone');
                                        if (await canLaunchUrl(url)) {
                                          await launchUrl(url);
                                        }
                                      },
                                      isDark: isDark,
                                    ),
                                    const Divider(height: 1),
                                    _buildMenuTile(
                                      icon: Iconsax.info_circle,
                                      title: 'عن $storeName',
                                      subtitle: settings.storeSubtitle.isNotEmpty ? settings.storeSubtitle : 'سوبرماركت ومخبز مركزي متكامل — أبحر، جدة',
                                      onTap: () => _showAboutDialog(context),
                                      isDark: isDark,
                                    ),
                                    const Divider(height: 1),
                                    _buildMenuTile(
                                      icon: Iconsax.trash,
                                      title: 'حذف الحساب والبيانات',
                                      subtitle: 'طلب حذف الحساب وجميع البيانات المرتبطة به نهائياً',
                                      onTap: () => _confirmDeleteAccount(context, user.id),
                                      isDark: isDark,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Logout Button
                      OutlinedButton.icon(
                        onPressed: () => _confirmLogout(context),
                        icon: const Icon(Iconsax.logout_1, color: AppColors.destructive, size: 18),
                        label: const Text(
                          'تسجيل الخروج',
                          style: TextStyle(
                            color: AppColors.destructive,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.destructive),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2333) : AppColors.lightSecondary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
      trailing: trailing ??
          const Icon(Icons.arrow_back_ios_new_rounded,
              size: 14, color: AppColors.lightMutedText),
      onTap: onTap,
    );
  }

  String _getRoleLabel(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'مدير النظام (Admin)';
      case UserRole.staff:
        return 'موظف تجهيز (Staff)';
      case UserRole.driver:
        return 'مندوب توصيل (Driver)';
      case UserRole.customer:
        return 'عميل درة أبحر';
    }
  }

  void _showChangePasswordDialog(BuildContext context, String userId) {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: const Text('تغيير كلمة المرور'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (passwordController.text.length < 6) {
                  toastification.show(
                    context: context,
                    title: const Text('كلمة المرور يجب أن تكون 6 أحرف على الأقل'),
                    type: ToastificationType.warning,
                    autoCloseDuration: const Duration(seconds: 3),
                    showProgressBar: true,
                  );
                  return;
                }
                if (passwordController.text != confirmController.text) {
                  toastification.show(
                    context: context,
                    title: const Text('كلمتا المرور غير متطابقتين'),
                    type: ToastificationType.error,
                    autoCloseDuration: const Duration(seconds: 3),
                    showProgressBar: true,
                  );
                  return;
                }
                context.read<AuthBloc>().add(
                      UpdateProfileRequested(
                        id: userId,
                        name: _nameController.text,
                        phone: _phoneController.text,
                        password: passwordController.text,
                      ),
                    );
                Navigator.of(dContext).pop();
                toastification.show(
                  context: context,
                  title: const Text('تم تحديث كلمة المرور بنجاح!'),
                  type: ToastificationType.success,
                  autoCloseDuration: const Duration(seconds: 3),
                  showProgressBar: true,
                );
              },
              child: const Text('تحديث'),
            ),
          ],
        );
      },
    );
  }

  void _showThemeDialog(BuildContext context) {
    final currentMode = context.read<ThemeCubit>().state;
    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Iconsax.colorfilter, color: AppColors.primary, size: 22),
              SizedBox(width: 8),
              Text('المظهر والثيم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Iconsax.sun_1, color: Colors.amber),
                title: const Text('الوضع النهاري (فاتح) ☀️', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('أبيض ناصع ومريح في النهار', style: TextStyle(fontSize: 11)),
                trailing: currentMode == ThemeMode.light
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  context.read<ThemeCubit>().setTheme(ThemeMode.light);
                  Navigator.of(dContext).pop();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Iconsax.moon, color: AppColors.primary),
                title: const Text('الوضع الليلي (داكن)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('كحلي ملكي داكن ومريح للعين', style: TextStyle(fontSize: 11)),
                trailing: currentMode == ThemeMode.dark
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  context.read<ThemeCubit>().setTheme(ThemeMode.dark);
                  Navigator.of(dContext).pop();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Iconsax.setting_2, color: Colors.blueGrey),
                title: const Text('تلقائي حسب الجهاز', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('يتوافق تلقائياً مع نظام هاتفك', style: TextStyle(fontSize: 11)),
                trailing: currentMode == ThemeMode.system
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  context.read<ThemeCubit>().setTheme(ThemeMode.system);
                  Navigator.of(dContext).pop();
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        );
      },
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final currentCode = context.read<LocaleCubit>().state.languageCode;
    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Iconsax.global, color: AppColors.primary, size: 22),
              SizedBox(width: 8),
              Text('لغة التطبيق / Language', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('ع', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 16)),
                  ),
                ),
                title: const Text('العربية (السعودية)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('اللغة الافتراضية مع واجهة RTL', style: TextStyle(fontSize: 11)),
                trailing: currentCode == 'ar'
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  context.read<LocaleCubit>().setLocale(const Locale('ar', 'SA'));
                  Navigator.of(dContext).pop();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('EN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 12)),
                  ),
                ),
                title: const Text('English (United States)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('English interface with LTR layout', style: TextStyle(fontSize: 11)),
                trailing: currentCode == 'en'
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  context.read<LocaleCubit>().setLocale(const Locale('en', 'US'));
                  Navigator.of(dContext).pop();
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    final settings = context.read<ProductsCubit>().state.settings;
    final storeName = settings.storeName.isNotEmpty ? settings.storeName : 'أسواق ومخابز درة ابحر';
    final storeSubtitle = settings.storeSubtitle.isNotEmpty
        ? settings.storeSubtitle
        : 'سوبرماركت ومخبز مركزي متكامل يخدم أحياء أبحر الشمالية والجنوبية وشمال جدة بأجود أنواع المواد الغذائية والمخبوزات الطازجة يومياً مع أسرع خدمة توصيل للمنازل.';
    final storeAddress = settings.storeAddress.isNotEmpty ? settings.storeAddress : 'حي الياقوت، أبحر الشمالية، جدة';

    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Iconsax.shop, color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  storeName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                storeSubtitle,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Iconsax.location, size: 16, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'المقر: $storeAddress',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'الإصدار: v1.0.0 (الإنتاج الرسمي)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        );
      },
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dContext) {
        return AlertDialog(
          title: const Text('تأكيد تسجيل الخروج'),
          content: const Text('هل أنت متأكد من رغبتك في تسجيل الخروج من حسابك؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dContext).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dContext).pop();
                context.read<AuthBloc>().add(LogoutRequested());
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
              child: const Text('تسجيل الخروج'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteAccount(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (dContext) {
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Iconsax.warning_2, color: AppColors.destructive, size: 22),
                  SizedBox(width: 8),
                  Text('حذف الحساب والبيانات', style: TextStyle(color: AppColors.destructive, fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              content: const Text(
                'هل أنت متأكد من رغبتك في حذف حسابك نهائياً؟\n\n'
                'وفقاً لمعايير الخصوصية، سيتم حذف جميع بياناتك الشخصية، وسجل طلباتك، وعناوينك المحفوظة فوراً ولا يمكن استرجاع الحساب بعد الحذف.',
                style: TextStyle(fontSize: 13, height: 1.5),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.of(dContext).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final authBloc = context.read<AuthBloc>();
                          setDialogState(() => isLoading = true);
                          try {
                            final client = ApiClient();
                            await client.dio.delete('/api/users?id=$userId');
                          } catch (_) {}
                          if (dContext.mounted) {
                            Navigator.of(dContext).pop();
                          }
                          authBloc.add(LogoutRequested());
                          toastification.show(
                            title: const Text('تم حذف حسابك وجميع بياناتك بنجاح'),
                            type: ToastificationType.success,
                            autoCloseDuration: const Duration(seconds: 4),
                          );
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
                  child: isLoading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('تأكيد حذف الحساب', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
