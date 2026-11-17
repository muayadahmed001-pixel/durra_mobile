import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/coupon_model.dart';
import '../../logic/admin/admin_cubit.dart';
import '../../logic/admin/admin_state.dart';

class AdminCouponsScreen extends StatelessWidget {
  const AdminCouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<AdminCubit, AdminState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.error!), backgroundColor: AppColors.destructive),
          );
          context.read<AdminCubit>().clearError();
        }
      },
      builder: (context, state) {
        final coupons = state.coupons;

        return Scaffold(
          appBar: AppBar(
            title: const Text('كوبونات وعروض الخصم'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: coupons.isEmpty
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
                      const Text('لا توجد كوبونات خصم نشطة حالياً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      const Text('اضغط على "كوبون جديد" لإنشاء كود خصم للعملاء', style: TextStyle(color: AppColors.lightMutedText, fontSize: 11)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: coupons.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildCouponCard(context, coupons[index], isDark);
                  },
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddCouponDialog(context),
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('كوبون جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        );
      },
    );
  }

  Widget _buildCouponCard(BuildContext context, CouponModel coupon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Iconsax.ticket_discount, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coupon.code,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'خصم ${coupon.discountType == "PERCENTAGE" ? "%${coupon.discountValue.toInt()}" : "${coupon.discountValue} ر.س"} • أدنى طلب: ${coupon.minOrderAmount} ر.س',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.lightMutedText),
                  ),
                ],
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 22, color: AppColors.destructive),
            tooltip: 'حذف الكوبون',
            onPressed: () => _confirmDeleteCoupon(context, coupon.id.isNotEmpty ? coupon.id : coupon.code),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCoupon(BuildContext context, String couponId) {
    showDialog(
      context: context,
      builder: (dContext) => AlertDialog(
        title: const Text('حذف الكوبون'),
        content: const Text('هل أنت متأكد من رغبتك في حذف هذا الكوبون نهائياً؟'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dContext).pop(), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () async {
              Navigator.of(dContext).pop();
              await context.read<AdminCubit>().deleteCoupon(couponId);
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _showAddCouponDialog(BuildContext context) {
    final codeCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    final minOrderCtrl = TextEditingController(text: '0');
    final maxDiscountCtrl = TextEditingController();
    String discountType = 'PERCENTAGE';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dContext) {
        return StatefulBuilder(
          builder: (context, setDState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: const Text('إضافة كود خصم جديد'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'كود الخصم (مثال: DURRA20)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: discountType,
                      decoration: const InputDecoration(labelText: 'نوع الخصم'),
                      items: const [
                        DropdownMenuItem(value: 'PERCENTAGE', child: Text('نسبة مئوية (%)')),
                        DropdownMenuItem(value: 'FIXED', child: Text('مبلغ ثابت (ر.س)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setDState(() => discountType = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: valueCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: discountType == 'PERCENTAGE' ? 'النسبة المئوية (%)' : 'قيمة الخصم (ر.س)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: minOrderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الحد الأدنى للطلب (ر.س)'),
                    ),
                    if (discountType == 'PERCENTAGE') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: maxDiscountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'الحد الأقصى للخصم (اختياري)'),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dContext).pop(),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final code = codeCtrl.text.trim().toUpperCase();
                          final val = double.tryParse(valueCtrl.text) ?? 0.0;
                          final minOrder = double.tryParse(minOrderCtrl.text) ?? 0.0;
                          final maxDisc = double.tryParse(maxDiscountCtrl.text);

                          if (code.isEmpty || val <= 0) return;

                          setDState(() => isSaving = true);
                          final ok = await context.read<AdminCubit>().saveCoupon(
                                code: code,
                                discountType: discountType,
                                discountValue: val,
                                minOrderAmount: minOrder,
                                maxDiscount: maxDisc,
                              );
                          setDState(() => isSaving = false);

                          if (ok && dContext.mounted) {
                            Navigator.of(dContext).pop();
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('حفظ الكوبون'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
