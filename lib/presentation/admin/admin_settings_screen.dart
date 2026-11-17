import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/settings_model.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _storeNameCtrl = TextEditingController();
  final _storeAddressCtrl = TextEditingController();
  final _storePhoneCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _deliveryFeeCtrl = TextEditingController();
  final _minOrderCtrl = TextEditingController();
  final _freeThresholdCtrl = TextEditingController();
  final _heroBadgeCtrl = TextEditingController();
  final _heroTitleCtrl = TextEditingController();
  final _heroSubtitleCtrl = TextEditingController();
  final _storeBusyNoticeCtrl = TextEditingController();
  bool _isStoreOpen = true;
  bool _settingsLoaded = false;
  bool _isSavingSettings = false;

  @override
  void dispose() {
    _storeNameCtrl.dispose();
    _storeAddressCtrl.dispose();
    _storePhoneCtrl.dispose();
    _whatsappCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    _minOrderCtrl.dispose();
    _freeThresholdCtrl.dispose();
    _heroBadgeCtrl.dispose();
    _heroTitleCtrl.dispose();
    _heroSubtitleCtrl.dispose();
    _storeBusyNoticeCtrl.dispose();
    super.dispose();
  }

  void _syncSettings(StoreSettingsModel settings) {
    if (!_settingsLoaded) {
      _settingsLoaded = true;
      _storeNameCtrl.text = settings.storeName;
      _storeAddressCtrl.text = settings.storeAddress;
      _storePhoneCtrl.text = settings.storePhone;
      _whatsappCtrl.text = settings.whatsappNumber;
      _deliveryFeeCtrl.text = '${settings.deliveryFee}';
      _minOrderCtrl.text = '${settings.minOrderAmount}';
      _freeThresholdCtrl.text = '${settings.freeDeliveryThreshold}';
      _heroBadgeCtrl.text = settings.heroBadge;
      _heroTitleCtrl.text = settings.heroTitle;
      _heroSubtitleCtrl.text = settings.heroSubtitle;
      _storeBusyNoticeCtrl.text = settings.storeBusyNotice;
      _isStoreOpen = settings.isStoreOpen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AdminCubit, AdminState>(
      builder: (context, state) {
        _syncSettings(state.settings);

        return Scaffold(
          appBar: AppBar(
            title: const Text('إعدادات المتجر والتوصيل'),
            leading: Navigator.of(context).canPop()
                ? IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Store Info & Delivery Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [AppColors.cardShadow],
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Iconsax.shop, color: AppColors.primary, size: 22),
                          SizedBox(width: 10),
                          Text('معلومات المتجر ورسوم التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 18),

                      TextFormField(
                        controller: _storeNameCtrl,
                        decoration: const InputDecoration(labelText: 'اسم السوبرماركت والمتجر'),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _storeAddressCtrl,
                        decoration: const InputDecoration(labelText: 'عنوان المتجر (الحي والشارع)'),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _storePhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'رقم هاتف المتجر للاتصال المباشر'),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _whatsappCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'رقم الواتساب للتواصل والطلبات'),
                      ),
                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'رسوم التوصيل يحددها موظف المتجر حسب موقع العميل عند قبول الطلب، والطلب متاح بأي قيمة دون حد أدنى.',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _freeThresholdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'حد التوصيل المجاني للطلب الكامل (ر.س)',
                          hintText: 'مثال: 150 (توصيل مجاني للطلبات فوق هذا المبلغ)',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Promotional Banner Settings
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [AppColors.cardShadow],
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Iconsax.discount_shape, color: AppColors.primary, size: 22),
                          SizedBox(width: 10),
                          Text('البانر الترويجي في واجهة العميل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 18),

                      TextFormField(
                        controller: _heroBadgeCtrl,
                        decoration: const InputDecoration(labelText: 'شارة العرض (مثل: توصيل سريع ومباشر)'),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _heroTitleCtrl,
                        decoration: const InputDecoration(labelText: 'العنوان الرئيسي للبانر (مثل: طازج يومياً إلى بابك)'),
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _heroSubtitleCtrl,
                        decoration: const InputDecoration(labelText: 'الوصف الترويجي أسفل العنوان'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Store Operational Status
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [AppColors.cardShadow],
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Iconsax.status, color: AppColors.primary, size: 22),
                          SizedBox(width: 10),
                          Text('حالة استقبال الطلبات وساعات العمل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 12),

                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('حالة المتجر الحالية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Text(
                          _isStoreOpen ? 'المتجر مفتوح ويستقبل الطلبات فوراً' : 'المتجر مغلق مؤقتاً',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _isStoreOpen ? const Color(0xFF059669) : AppColors.destructive,
                          ),
                        ),
                        value: _isStoreOpen,
                        onChanged: (val) => setState(() => _isStoreOpen = val),
                        activeTrackColor: AppColors.primary,
                      ),
                      if (!_isStoreOpen) ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _storeBusyNoticeCtrl,
                          decoration: const InputDecoration(labelText: 'رسالة التنبيه للعملاء عند الإغلاق'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Save Button
                ElevatedButton.icon(
                  onPressed: _isSavingSettings
                      ? null
                      : () async {
                          setState(() => _isSavingSettings = true);
                          final updatedSettings = StoreSettingsModel(
                            storeName: _storeNameCtrl.text.trim(),
                            storeAddress: _storeAddressCtrl.text.trim(),
                            storePhone: _storePhoneCtrl.text.trim(),
                            whatsappNumber: _whatsappCtrl.text.trim(),
                            deliveryFee: 0.0,
                            minOrderAmount: 0.0,
                            freeDeliveryThreshold: double.tryParse(_freeThresholdCtrl.text) ?? 150.0,
                            heroBadge: _heroBadgeCtrl.text.trim(),
                            heroTitle: _heroTitleCtrl.text.trim(),
                            heroSubtitle: _heroSubtitleCtrl.text.trim(),
                            isStoreOpen: _isStoreOpen,
                            storeBusyNotice: _storeBusyNoticeCtrl.text.trim(),
                            driverIssueReasons: state.settings.driverIssueReasons,
                            deliveryTimeSlots: state.settings.deliveryTimeSlots,
                            substitutionOptions: state.settings.substitutionOptions,
                            ratingTags: state.settings.ratingTags,
                            storeSubtitle: state.settings.storeSubtitle,
                            storeLatitude: state.settings.storeLatitude,
                            storeLongitude: state.settings.storeLongitude,
                          );

                          final ok = await context.read<AdminCubit>().saveSettings(updatedSettings);
                          setState(() => _isSavingSettings = false);

                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تم حفظ وتحديث إعدادات المتجر في قاعدة البيانات بنجاح!'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: _isSavingSettings
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('حفظ كافة التعديلات في قاعدة البيانات', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
