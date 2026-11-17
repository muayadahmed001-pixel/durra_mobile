import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_colors.dart';
import '../../../logic/auth/auth_bloc.dart';
import '../../../logic/auth/auth_state.dart';
import '../../../logic/cart/cart_cubit.dart';
import '../../../logic/cart/cart_state.dart';
import '../../../logic/checkout/checkout_cubit.dart';
import '../../../logic/checkout/checkout_state.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../data/models/saved_address_model.dart';
import '../../../data/services/saved_addresses_service.dart';
import '../../auth/login_screen.dart';
import 'google_map_address_picker.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _couponController = TextEditingController();

  List<SavedAddressModel> _savedAddresses = [];
  SavedAddressModel? _selectedSavedAddress;

  @override
  void initState() {
    super.initState();
    // Always start at step 1 (Address & Map) on every checkout session
    context.read<CheckoutCubit>().setStep(1);
    _loadSavedAddresses();
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      _nameController.text = authState.user.name;
      _phoneController.text = authState.user.phone;
      if (authState.user.address != null) {
        _addressController.text = authState.user.address!;
      }
      context.read<CheckoutCubit>().initUserData(
            name: authState.user.name,
            phone: authState.user.phone,
            address: authState.user.address,
          );
    }
  }

  Future<void> _loadSavedAddresses() async {
    final list = await SavedAddressesService.instance.getAddresses();
    if (mounted) {
      setState(() {
        _savedAddresses = list;
        if (list.isNotEmpty && _addressController.text.isEmpty) {
          final def = list.firstWhere((a) => a.isDefault, orElse: () => list.first);
          _selectSavedAddress(def);
        }
      });
    }
  }

  void _selectSavedAddress(SavedAddressModel addr) {
    setState(() {
      _selectedSavedAddress = addr;
      _addressController.text = addr.fullAddress;
      if (addr.notes != null && addr.notes!.isNotEmpty) {
        _notesController.text = addr.notes!;
      }
    });
    context.read<CheckoutCubit>().setLocation(
          lat: addr.latitude,
          lng: addr.longitude,
          addressName: addr.fullAddress,
        );
    context.read<CheckoutCubit>().updateAddress(addr.fullAddress);
    if (addr.notes != null) {
      context.read<CheckoutCubit>().setNotes(addr.notes!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<CheckoutCubit, CheckoutState>(
      listener: (context, state) {
        if (state.submitError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.submitError!),
              backgroundColor: AppColors.destructive,
            ),
          );
        }
      },
      builder: (context, checkoutState) {
        return BlocBuilder<CartCubit, CartState>(
          builder: (context, cartState) {
            final cartItems = cartState.items;
            final subtotal = cartState.subtotal;
            final fee = checkoutState.calculateDeliveryFee(subtotal);
            final discount = checkoutState.calculateDiscount(subtotal);
            final total = checkoutState.calculateTotal(subtotal);
            final isMinMet = checkoutState.isMinimumMet(subtotal);

            return Scaffold(
              appBar: AppBar(
                title: const Text('إتمام الطلب'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
                  onPressed: () {
                    if (checkoutState.currentStep > 1) {
                      context.read<CheckoutCubit>().setStep(checkoutState.currentStep - 1);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),
              body: SafeArea(
                child: Column(
                  children: [
                    if (!checkoutState.settings.isStoreOpen)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.pause_circle_filled_rounded, color: Color(0xFFDC2626), size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'نعتذر، استقبال الطلبات متوقف مؤقتاً',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    checkoutState.settings.storeBusyNotice,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFFB91C1C)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Step Stepper Indicator
                    _buildStepIndicator(checkoutState.currentStep, isDark),

                    // Step Content
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: checkoutState.currentStep == 1
                              ? _buildStep1Address(checkoutState, isDark)
                              : checkoutState.currentStep == 2
                                  ? _buildStep2Payment(checkoutState, subtotal, isDark)
                                  : _buildStep3Review(checkoutState, cartItems, subtotal, fee, discount, total, isMinMet, isDark),
                        ),
                      ),
                    ),

                    // Bottom Navigation / Action Button
                    _buildBottomBar(
                      checkoutState,
                      cartItems,
                      subtotal,
                      total,
                      isMinMet,
                      isDark,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStepIndicator(int currentStep, bool isDark) {
    const steps = [
      {'num': 1, 'title': 'العنوان'},
      {'num': 2, 'title': 'الدفع'},
      {'num': 3, 'title': 'المراجعة'},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: steps.map((s) {
          final stepNum = s['num'] as int;
          final isCompleted = currentStep > stepNum;
          final isCurrent = currentStep == stepNum;

          return Expanded(
            child: Row(
              children: [
                InkWell(
                  onTap: () => context.read<CheckoutCubit>().setStep(stepNum),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompleted
                                ? AppColors.primary
                                : isCurrent
                                    ? AppColors.primary
                                    : (isDark ? const Color(0xFF1E2D24) : const Color(0xFFEFF3F0)),
                          ),
                          child: Center(
                            child: isCompleted
                                ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                                : Text(
                                    '$stepNum',
                                    style: TextStyle(
                                      color: isCurrent ? Colors.white : AppColors.lightMutedText,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s['title'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                            color: isCurrent
                                ? (isDark ? AppColors.darkText : AppColors.lightText)
                                : AppColors.lightMutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (stepNum < 3)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      color: isCompleted
                          ? AppColors.primary
                          : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Step 1: Address & Contact ──────────────────────────
  Widget _buildStep1Address(CheckoutState state, bool isDark) {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Contact details
        _buildSectionCard(
          title: 'معلومات الاتصال',
          icon: Icons.person_outline_rounded,
          isDark: isDark,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                onChanged: (val) => context
                    .read<CheckoutCubit>()
                    .updateContact(name: val, phone: _phoneController.text),
                decoration: const InputDecoration(
                  labelText: 'الاسم كاملًا',
                  prefixIcon: Icon(Icons.person_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.right,
                onChanged: (val) => context
                    .read<CheckoutCubit>()
                    .updateContact(name: _nameController.text, phone: val),
                decoration: const InputDecoration(
                  labelText: 'رقم الجوال',
                  prefixIcon: Icon(Icons.phone_iphone_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Google Maps GPS Interactive Location Picker ──
        _buildSectionCard(
          title: 'تحديد موقع التوصيل عبر الخريطة',
          icon: Icons.map_rounded,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Saved Addresses Dropdown if available
              if (_savedAddresses.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.primaryDark : AppColors.primary).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: (isDark ? AppColors.primaryDark : AppColors.primary).withValues(alpha: 0.35),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<SavedAddressModel>(
                      value: _selectedSavedAddress,
                      isExpanded: true,
                      hint: const Row(
                        children: [
                          Icon(Iconsax.bookmark, size: 18, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text('اختر من عناوينك المحفوظة مسبقاً', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                      items: _savedAddresses.map((addr) {
                        return DropdownMenuItem<SavedAddressModel>(
                          value: addr,
                          child: Row(
                            children: [
                              const Icon(Iconsax.location, size: 16, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${addr.title} - ${addr.fullAddress}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) _selectSavedAddress(val);
                      },
                    ),
                  ),
                ),
              ],

              GoogleMapAddressPicker(
                currentLat: state.latitude ?? 21.7645,
                currentLng: state.longitude ?? 39.1234,
                onLocationChanged: (lat, lng, addressName) {
                  context.read<CheckoutCubit>().setLocation(
                        lat: lat,
                        lng: lng,
                        addressName: addressName,
                      );
                  _addressController.text = addressName;
                },
              ),
              const SizedBox(height: 14),

              // Detailed Address Input
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                onChanged: (val) => context.read<CheckoutCubit>().updateAddress(val),
                decoration: const InputDecoration(
                  labelText: 'تفاصيل العنوان (الشارع، رقم المبنى/الفيلا، علامة مميزة)',
                  hintText: 'اكتب تفاصيل العنوان أو حدده من الخريطة أعلاه',
                  prefixIcon: Icon(Icons.home_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 12),

              // Delivery Notes for Driver
              TextFormField(
                controller: _notesController,
                onChanged: (val) => context.read<CheckoutCubit>().setNotes(val),
                decoration: const InputDecoration(
                  labelText: 'ملاحظات للسائق (اختياري)',
                  hintText: 'مثال: رن الجرس واترك الطلب عند الباب',
                  prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 2: Payment & Coupon ───────────────────────────
  Widget _buildStep2Payment(CheckoutState state, double subtotal, bool isDark) {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Payment methods
        _buildSectionCard(
          title: 'طريقة الدفع',
          icon: Icons.payment_rounded,
          isDark: isDark,
          child: Column(
            children: [
              _buildPaymentOption(
                title: 'الدفع نقدًا عند الاستلام (كاش)',
                subtitle: 'ادفع للسائق نقدًا فور استلام طلبك ومطابقته',
                icon: Icons.money_rounded,
                value: 'CASH',
                selectedValue: state.paymentMethod,
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF242B28) : const Color(0xFFF3F7F4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'طرق الدفع الإلكتروني (مدى / Apple Pay) ستتوفر قريباً، الدفع المعتمد حالياً هو نقداً عند الاستلام.',
                        style: TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Coupon Code Card
        _buildSectionCard(
          title: 'كوبون الخصم',
          icon: Icons.discount_outlined,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.appliedCoupon == null) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _couponController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'أدخل كود الخصم (مثال: DURRA10)',
                          prefixIcon: Icon(Icons.confirmation_number_outlined, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: state.isValidatingCoupon
                          ? null
                          : () {
                              context
                                  .read<CheckoutCubit>()
                                  .applyCoupon(_couponController.text);
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      child: state.isValidatingCoupon
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('تطبيق'),
                    ),
                  ],
                ),
                if (state.couponError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.couponError!,
                    style: const TextStyle(color: AppColors.destructive, fontSize: 12),
                  ),
                ],
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'تم تطبيق الكوبون: ${state.appliedCoupon!.code}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'خصم ${state.calculateDiscount(subtotal).toStringAsFixed(2)} ر.س',
                              style: const TextStyle(
                                color: AppColors.lightMutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.destructive),
                        onPressed: () {
                          context.read<CheckoutCubit>().removeCoupon();
                          _couponController.clear();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 3: Review & Summary ───────────────────────────
  Widget _buildStep3Review(
    CheckoutState state,
    List<dynamic> cartItems,
    double subtotal,
    double fee,
    double discount,
    double total,
    bool isMinMet,
    bool isDark,
  ) {
    return Column(
      key: const ValueKey(3),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Items list preview
        _buildSectionCard(
          title: 'المنتجات المطلوبة (${cartItems.length})',
          icon: Icons.shopping_bag_outlined,
          isDark: isDark,
          child: Column(
            children: cartItems.map((item) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFE8F5EE),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${item.quantity}x',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.product.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkText : AppColors.lightText,
                        ),
                      ),
                    ),
                    Text(
                      '${item.total.toStringAsFixed(2)} ر.س',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        // Delivery info summary
        _buildSectionCard(
          title: 'وجهة التوصيل',
          icon: Icons.map_outlined,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.lightMutedText),
                  const SizedBox(width: 6),
                  Text(
                    '${state.customerName} (${state.customerPhone})',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.deliveryAddress,
                      style: const TextStyle(fontSize: 12, color: AppColors.lightMutedText),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.flash_on_rounded, size: 16, color: Color(0xFFFFA000)),
                  const SizedBox(width: 6),
                  const Text(
                    'توصيل سريع',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              if (state.latitude != null && state.longitude != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.pin_drop_rounded, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'موقع GPS: ${state.latitude!.toStringAsFixed(4)}°, ${state.longitude!.toStringAsFixed(4)}°',
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppColors.lightMutedText),
                    ),
                  ],
                ),
              ],
              if (state.notes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'ملاحظات: ${state.notes}',
                  style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Cost breakdown invoice
        _buildSectionCard(
          title: 'تفاصيل الفاتورة',
          icon: Icons.receipt_long_outlined,
          isDark: isDark,
          child: Column(
            children: [
              _buildPriceRow('مجموع المنتجات', '${subtotal.toStringAsFixed(2)} ر.س', isDark),
              const SizedBox(height: 6),
              _buildPriceRow(
                'رسوم التوصيل',
                state.isFreeDelivery(subtotal) ? 'توصيل مجاني' : 'يحددها المتجر عند الاستلام',
                isDark,
                isHighlight: state.isFreeDelivery(subtotal),
              ),
              if (!state.isFreeDelivery(subtotal)) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E2D24) : const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 14, color: AppColors.primary),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'سيتم تحديد رسوم التوصيل من قبل موظف المتجر حسب موقعك وتفاصيل الطلب',
                          style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (discount > 0) ...[
                const SizedBox(height: 6),
                _buildPriceRow(
                  'خصم الكوبون',
                  '- ${discount.toStringAsFixed(2)} ر.س',
                  isDark,
                  isHighlight: true,
                ),
              ],
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الإجمالي النهائي',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  Text(
                    '${total.toStringAsFixed(2)} ر.س',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),
        // Free Delivery progress / celebration (only shown when free delivery threshold is configured and exceeded)
        if (state.settings.freeDeliveryThreshold > 0 && subtotal >= state.settings.freeDeliveryThreshold)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Color(0xFF059669), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'تهانينا! مؤهل للتوصيل المجاني للطلب بالكامل',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF065F46)),
                  ),
                ),
              ],
            ),
          )
        else if (state.settings.freeDeliveryThreshold > 0)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_shipping_outlined, color: Color(0xFF2563EB), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'أضف بـ ${(state.settings.freeDeliveryThreshold - subtotal).toStringAsFixed(1)} ر.س إضافية للحصول على توصيل مجاني!',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Bottom Bar ─────────────────────────────────────────
  Widget _buildBottomBar(
    CheckoutState state,
    List<dynamic> cartItems,
    double subtotal,
    double total,
    bool isMinMet,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        boxShadow: const [AppColors.floatingShadow],
        border: Border(top: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('المبلغ الإجمالي',
                    style: TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                Text(
                  '${total.toStringAsFixed(2)} ر.س',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: state.isSubmitting
                ? null
                : () async {
                    if (state.currentStep == 1) {
                      final name = _nameController.text.trim();
                      final phone = _phoneController.text.trim();
                      final address = _addressController.text.trim();

                      if (name.length < 2) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('يرجى إدخال الاسم كاملًا')),
                        );
                        return;
                      }
                      if (phone.length < 8) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('يرجى إدخال رقم هاتف صحيح')),
                        );
                        return;
                      }
                      if (address.length < 4) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('يرجى تحديد حي أو عنوان صحيح')),
                        );
                        return;
                      }

                      context.read<CheckoutCubit>().updateContact(name: name, phone: phone);
                      context.read<CheckoutCubit>().updateAddress(address);
                      context.read<CheckoutCubit>().setStep(2);
                    } else if (state.currentStep == 2) {
                      context.read<CheckoutCubit>().setStep(3);
                    } else if (state.currentStep == 3) {
                      final authState = context.read<AuthBloc>().state;
                      if (authState is! Authenticated) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('يجب تسجيل الدخول أو إنشاء حساب لتأكيد طلبك وتتبع السائق'),
                            backgroundColor: AppColors.warning,
                          ),
                        );
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                        return;
                      }

                      final name = _nameController.text.trim().isNotEmpty
                          ? _nameController.text.trim()
                          : authState.user.name;
                      final phone = _phoneController.text.trim().isNotEmpty
                          ? _phoneController.text.trim()
                          : authState.user.phone;
                      final address = _addressController.text.trim().isNotEmpty
                          ? _addressController.text.trim()
                          : (authState.user.address ?? 'حي الياقوت، أبحر الشمالية');

                      context.read<CheckoutCubit>().updateContact(name: name, phone: phone);
                      context.read<CheckoutCubit>().updateAddress(address);

                      final order = await context.read<CheckoutCubit>().submitOrder(cartItems.cast());
                      if (order != null && mounted) {
                        HapticFeedback.heavyImpact();
                        context.read<CartCubit>().clearCart();
                        context.read<CheckoutCubit>().reset();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => OrderSuccessScreen(order: order),
                          ),
                        );
                      }
                    }
                  },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: state.isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : Text(
                    state.currentStep == 3 ? 'تأكيد الطلب الآن' : 'متابعة الخطوة التالية',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [AppColors.cardShadow],
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    required String selectedValue,
    required bool isDark,
  }) {
    final isSelected = value == selectedValue;

    return InkWell(
      onTap: () => context.read<CheckoutCubit>().setPaymentMethod(value),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF1E2D24) : const Color(0xFFE8F5EE))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : AppColors.lightMutedText, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isDark ? AppColors.darkText : AppColors.lightText,
                      )),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 11, color: AppColors.lightMutedText)),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? AppColors.primary : AppColors.lightMutedText,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, bool isDark, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.lightMutedText)),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
            color: isHighlight
                ? AppColors.primary
                : (isDark ? AppColors.darkText : AppColors.lightText),
          ),
        ),
      ],
    );
  }
}
