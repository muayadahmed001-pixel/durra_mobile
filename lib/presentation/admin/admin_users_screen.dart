import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/user_model.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _userRoleFilter = 'ALL';
  final TextEditingController _userSearchCtrl = TextEditingController();
  String _userSearchQuery = '';

  @override
  void dispose() {
    _userSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AdminCubit, AdminState>(
      builder: (context, state) {
        final allUsers = state.users;
        final filteredUsers = allUsers.where((u) {
          final matchesRole = _userRoleFilter == 'ALL' || u.role.name.toUpperCase() == _userRoleFilter;
          final q = _userSearchQuery.trim().toLowerCase();
          final matchesQuery = q.isEmpty ||
              u.name.toLowerCase().contains(q) ||
              u.phone.contains(q) ||
              u.email.toLowerCase().contains(q);
          return matchesRole && matchesQuery;
        }).toList();

        final customerCount = allUsers.where((u) => u.role == UserRole.customer).length;
        final driverCount = allUsers.where((u) => u.role == UserRole.driver).length;
        final staffCount = allUsers.where((u) => u.role == UserRole.staff).length;
        final adminCount = allUsers.where((u) => u.role == UserRole.admin).length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('إدارة المستخدمين والسائقين'),
            leading: Navigator.of(context).canPop()
                ? IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
          ),
          body: Column(
            children: [
              // User Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: TextField(
                    controller: _userSearchCtrl,
                    onChanged: (val) => setState(() => _userSearchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'ابحث بالاسم، رقم الجوال، أو البريد...',
                      prefixIcon: const Icon(Iconsax.search_normal, color: AppColors.primary, size: 20),
                      suffixIcon: _userSearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _userSearchCtrl.clear();
                                setState(() => _userSearchQuery = '');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),

              // Role Filter Chips with live badges
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _buildFilterChip('الكل (${allUsers.length})', 'ALL'),
                    const SizedBox(width: 8),
                    _buildFilterChip('الزبائن ($customerCount)', 'CUSTOMER'),
                    const SizedBox(width: 8),
                    _buildFilterChip('السائقين ($driverCount)', 'DRIVER'),
                    const SizedBox(width: 8),
                    _buildFilterChip('الموظفين ($staffCount)', 'STAFF'),
                    const SizedBox(width: 8),
                    _buildFilterChip('المدراء ($adminCount)', 'ADMIN'),
                  ],
                ),
              ),

              // Users List
              Expanded(
                child: filteredUsers.isEmpty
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
                            const Text('لا يوجد مستخدمون مطابقون للبحث', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            const Text('يمكنك إضافة مستخدم جديد بالضغط على الزر بالأسفل', style: TextStyle(color: AppColors.lightMutedText, fontSize: 11)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                        itemCount: filteredUsers.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          return _buildUserCard(filteredUsers[index], isDark);
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddUserDialog(context),
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.person_add_rounded, color: Colors.white),
            label: const Text('مستخدم جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, String roleKey) {
    final isSelected = _userRoleFilter == roleKey;
    return GestureDetector(
      onTap: () => setState(() => _userRoleFilter = roleKey),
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

  Widget _buildUserCard(UserModel user, bool isDark) {
    Color roleColor;
    String roleName;
    IconData roleIcon;

    switch (user.role) {
      case UserRole.admin:
        roleColor = const Color(0xFF7C3AED);
        roleName = 'مدير عام';
        roleIcon = Iconsax.crown;
        break;
      case UserRole.staff:
        roleColor = const Color(0xFFD97706);
        roleName = 'موظف متجر';
        roleIcon = Iconsax.shop;
        break;
      case UserRole.driver:
        roleColor = const Color(0xFF059669);
        roleName = 'سائق توصيل';
        roleIcon = Iconsax.truck;
        break;
      case UserRole.customer:
        roleColor = const Color(0xFF0284C7);
        roleName = 'عميل';
        roleIcon = Iconsax.user;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(
          color: user.isActive
              ? (isDark ? AppColors.darkBorder : AppColors.lightBorder)
              : AppColors.destructive.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: roleColor.withValues(alpha: 0.15),
                child: Icon(roleIcon, color: roleColor, size: 20),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            user.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            roleName,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: roleColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.phone,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.lightMutedText),
                    ),
                    if (user.email.isNotEmpty && !user.email.contains('@durra-abhar.com'))
                      Text(
                        user.email,
                        style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: user.isActive
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : AppColors.destructive.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      user.isActive ? 'مفعّل' : 'معطّل',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: user.isActive ? AppColors.primary : AppColors.destructive,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: user.isActive,
                    activeTrackColor: AppColors.primary,
                    onChanged: (val) {
                      context.read<AdminCubit>().toggleUserStatus(user.id, val);
                    },
                  ),
                ],
              ),
            ],
          ),

          if (user.role == UserRole.driver && (user.vehiclePlate != null || user.vehicleType != null)) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF132018) : const Color(0xFFE8F5EE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.directions_car_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'مركبة السائق: ${user.vehicleType ?? "سيارة"} • اللوحة: ${user.vehiclePlate ?? "غير مسجلة"}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 6),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.phone_outlined, size: 18, color: AppColors.primary),
                    tooltip: 'اتصال هاتفي',
                    onPressed: () async {
                      final uri = Uri.parse('tel:${user.phone}');
                      if (await canLaunchUrl(uri)) await launchUrl(uri);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.chat_outlined, size: 18, color: Color(0xFF25D366)),
                    tooltip: 'مراسلة واتساب',
                    onPressed: () async {
                      final clean = user.phone.replaceAll(RegExp(r'[^\d]'), '');
                      final uri = Uri.parse('https://wa.me/$clean');
                      if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                  ),
                ],
              ),

              InkWell(
                onTap: () => _showEditUserDialog(context, user),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                      Icon(Icons.edit_note_rounded, size: 17, color: isDark ? AppColors.primaryDark : AppColors.primary),
                      const SizedBox(width: 5),
                      Text(
                        'تعديل الصلاحيات والبيانات',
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
            ],
          ),
        ],
      ),
    );
  }

  void _showAddUserDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: '123456');
    final emailCtrl = TextEditingController();
    final vehicleTypeCtrl = TextEditingController(text: 'سيارة');
    final vehiclePlateCtrl = TextEditingController();
    String selectedRole = 'CUSTOMER';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDState) {
            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.82,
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
                      const Row(
                        children: [
                          Icon(Icons.person_add_rounded, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text('إضافة مستخدم جديد للنظام', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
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
                        TextFormField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(labelText: 'الاسم الكامل *'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'رقم الجوال *',
                            hintText: '05xxxxxxxx',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: passCtrl,
                          decoration: const InputDecoration(labelText: 'كلمة المرور * (افتراضياً 123456)'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedRole,
                          decoration: const InputDecoration(labelText: 'الدور والصلاحية *'),
                          items: const [
                            DropdownMenuItem(value: 'CUSTOMER', child: Text('عميل (CUSTOMER)')),
                            DropdownMenuItem(value: 'DRIVER', child: Text('سائق توصيل (DRIVER)')),
                            DropdownMenuItem(value: 'STAFF', child: Text('موظف متجر (STAFF)')),
                            DropdownMenuItem(value: 'ADMIN', child: Text('مدير نظام (ADMIN)')),
                          ],
                          onChanged: (val) {
                            if (val != null) setDState(() => selectedRole = val);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'البريد الإلكتروني (اختياري)'),
                        ),
                        if (selectedRole == 'DRIVER') ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: vehicleTypeCtrl,
                            decoration: const InputDecoration(labelText: 'نوع المركبة (سيارة، دباب، فان)'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: vehiclePlateCtrl,
                            decoration: const InputDecoration(labelText: 'رقم لوحة المركبة'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final name = nameCtrl.text.trim();
                                  final phone = phoneCtrl.text.trim();
                                  final pass = passCtrl.text.trim();
                                  if (name.isEmpty || phone.isEmpty || pass.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('يرجى تعبئة كافة الحقول المطلوبة')),
                                    );
                                    return;
                                  }

                                  setDState(() => isSaving = true);
                                  final ok = await context.read<AdminCubit>().createUser(
                                        name: name,
                                        phone: phone,
                                        password: pass,
                                        role: selectedRole,
                                        email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
                                        vehicleType: selectedRole == 'DRIVER' ? vehicleTypeCtrl.text.trim() : null,
                                        vehiclePlate: selectedRole == 'DRIVER' ? vehiclePlateCtrl.text.trim() : null,
                                      );
                                  setDState(() => isSaving = false);

                                  if (ok && sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم إنشاء المستخدم وإضافته بنجاح!'),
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
                              : const Text('إضافة المستخدم للنظام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                        const SizedBox(height: 16),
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

  void _showEditUserDialog(BuildContext context, UserModel user) {
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final passCtrl = TextEditingController();
    final vehicleTypeCtrl = TextEditingController(text: user.vehicleType ?? 'سيارة');
    final vehiclePlateCtrl = TextEditingController(text: user.vehiclePlate ?? '');
    String selectedRole = user.role.name.toUpperCase();
    bool isActive = user.isActive;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDState) {
            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.82,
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
                      Text('تعديل بيانات: ${user.name}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                        TextFormField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'رقم الجوال'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedRole,
                          decoration: const InputDecoration(labelText: 'الصلاحية والدور'),
                          items: const [
                            DropdownMenuItem(value: 'CUSTOMER', child: Text('عميل (CUSTOMER)')),
                            DropdownMenuItem(value: 'DRIVER', child: Text('سائق توصيل (DRIVER)')),
                            DropdownMenuItem(value: 'STAFF', child: Text('موظف متجر (STAFF)')),
                            DropdownMenuItem(value: 'ADMIN', child: Text('مدير نظام (ADMIN)')),
                          ],
                          onChanged: (val) {
                            if (val != null) setDState(() => selectedRole = val);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: passCtrl,
                          decoration: const InputDecoration(
                            labelText: 'إعادة تعيين كلمة المرور',
                            hintText: 'اتركه فارغاً لعدم التغيير',
                          ),
                        ),
                        if (selectedRole == 'DRIVER') ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: vehicleTypeCtrl,
                            decoration: const InputDecoration(labelText: 'نوع المركبة (سيارة، دباب)'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: vehiclePlateCtrl,
                            decoration: const InputDecoration(labelText: 'رقم اللوحة'),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          title: const Text('حالة الحساب والتفعيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text(isActive ? 'الحساب مفعّل ويسمح بالدخول' : 'الحساب معطّل ومحظور مؤقتاً', style: const TextStyle(fontSize: 11)),
                          value: isActive,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) => setDState(() => isActive = val),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  setDState(() => isSaving = true);
                                  final ok = await context.read<AdminCubit>().updateUser(
                                        id: user.id,
                                        name: nameCtrl.text.trim(),
                                        phone: phoneCtrl.text.trim(),
                                        password: passCtrl.text.trim().isNotEmpty ? passCtrl.text.trim() : null,
                                        role: selectedRole,
                                        vehicleType: selectedRole == 'DRIVER' ? vehicleTypeCtrl.text.trim() : null,
                                        vehiclePlate: selectedRole == 'DRIVER' ? vehiclePlateCtrl.text.trim() : null,
                                        isActive: isActive,
                                      );
                                  setDState(() => isSaving = false);

                                  if (ok && sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم تحديث بيانات المستخدم بنجاح!'),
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
                              : const Text('حفظ التعديلات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ),
                        const SizedBox(height: 16),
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
}
