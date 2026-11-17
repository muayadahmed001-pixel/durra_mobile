import 'dart:convert';
import '../../core/constants/abhar_districts.dart';

class StoreSettingsModel {
  final String storeName;
  final String storeSubtitle;
  final double deliveryFee;
  final double minOrderAmount;
  final double freeDeliveryThreshold;
  final bool isStoreOpen;
  final String storeBusyNotice;
  final String storePhone;
  final String whatsappNumber;
  final String storeAddress;
  final double storeLatitude;
  final double storeLongitude;
  final String currency;
  final String heroBadge;
  final String heroTitle;
  final String heroSubtitle;
  final List<String> deliveryTimeSlots;
  final List<String> substitutionOptions;
  final List<String> ratingTags;
  final List<String> driverIssueReasons;
  final String? coveredDistrictsRaw;

  const StoreSettingsModel({
    this.storeName = 'أسواق ومخابز درة ابحر المركزية',
    this.storeSubtitle = 'طازج يومياً إلى باب منزلك في أبحر وجدة',
    this.deliveryFee = 15.0,
    this.minOrderAmount = 50.0,
    this.freeDeliveryThreshold = 0.0,
    this.isStoreOpen = true,
    this.storeBusyNotice = 'المتجر يعمل بصورة طبيعية لتجهيز طلباتكم بكل حب',
    this.storePhone = '0500000000',
    this.whatsappNumber = '+966500000000',
    this.storeAddress = 'شارع عابر القارات، أبحر، جدة',
    this.storeLatitude = 21.7645,
    this.storeLongitude = 39.1234,
    this.currency = 'ر.س',
    this.heroBadge = 'توصيل سريع ومباشر',
    this.heroTitle = 'طازج يومياً إلى باب منزلك',
    this.heroSubtitle = 'مخبوزات ساخنة وخضار وفواكه طازجة ومواد تموينية لجميع أحياء أبحر الشمالية',
    this.deliveryTimeSlots = const [
      'توصيل سريع',
      'مساء اليوم (06:00 م - 09:00 م)',
      'غداً صباحاً (09:00 ص - 12:00 م)',
    ],
    this.substitutionOptions = const [
      'الاتصال بي للاستبدال',
      'اختيار أفضل بديل متاح',
      'إلغاء الصنف ومتابعة الطلب',
    ],
    this.ratingTags = const [
      'توصيل سريع',
      'أصناف طازجة',
      'سائق محترم',
      'تغليف ممتاز',
    ],
    this.driverIssueReasons = const [
      'العميل لا يجيب على الاتصال',
      'العنوان غير واضح / غير دقيق',
      'عطل مفاجئ في المركبة',
      'صنف تالف أثناء النقل',
    ],
    this.coveredDistrictsRaw,
  });

  List<AbharDistrict> get districts {
    if (coveredDistrictsRaw != null && coveredDistrictsRaw!.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(coveredDistrictsRaw!);
        if (decoded is List) {
          return decoded.map((e) => AbharDistrict.fromJson(e as Map<String, dynamic>)).toList();
        }
      } catch (_) {}
    }
    return AbharDistricts.list;
  }

  factory StoreSettingsModel.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic raw, List<String> fallback) {
      if (raw == null) return fallback;
      if (raw is List) return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) return decoded.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        } catch (_) {
          return raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      }
      return fallback;
    }

    return StoreSettingsModel(
      storeName: json['store_name']?.toString() ?? 'أسواق ومخابز درة ابحر المركزية',
      storeSubtitle: json['store_subtitle']?.toString() ?? 'طازج يومياً إلى باب منزلك في أبحر وجدة',
      deliveryFee: double.tryParse(json['delivery_fee']?.toString() ?? '') ?? 15.0,
      minOrderAmount: double.tryParse(json['min_order_amount']?.toString() ?? '') ?? 50.0,
      freeDeliveryThreshold:
          double.tryParse(json['free_delivery_threshold']?.toString() ?? '') ?? 0.0,
      isStoreOpen: json['is_store_open'] == null
          ? true
          : (json['is_store_open'].toString() == 'true'),
      storeBusyNotice: json['store_busy_notice']?.toString() ??
          'المتجر يعمل بصورة طبيعية لتجهيز طلباتكم بكل حب',
      storePhone: json['store_phone']?.toString() ?? '0500000000',
      whatsappNumber: json['whatsapp_number']?.toString() ?? '+966500000000',
      storeAddress: json['store_address']?.toString() ?? 'شارع عابر القارات، أبحر، جدة',
      storeLatitude: double.tryParse(json['store_latitude']?.toString() ?? '') ?? 21.7645,
      storeLongitude: double.tryParse(json['store_longitude']?.toString() ?? '') ?? 39.1234,
      currency: json['currency']?.toString() ?? 'ر.س',
      heroBadge: json['hero_badge']?.toString() ?? 'توصيل سريع ومباشر',
      heroTitle: json['hero_title']?.toString() ?? 'طازج يومياً إلى باب منزلك',
      heroSubtitle: json['hero_subtitle']?.toString() ??
          'مخبوزات ساخنة وخضار وفواكه طازجة ومواد تموينية لجميع أحياء أبحر الشمالية',
      deliveryTimeSlots: parseList(json['delivery_time_slots'], const [
        'توصيل سريع',
        'مساء اليوم (06:00 م - 09:00 م)',
        'غداً صباحاً (09:00 ص - 12:00 م)',
      ]),
      substitutionOptions: parseList(json['substitution_options'], const [
        'الاتصال بي للاستبدال',
        'اختيار أفضل بديل متاح',
        'إلغاء الصنف ومتابعة الطلب',
      ]),
      ratingTags: parseList(json['rating_tags'], const [
        'توصيل سريع',
        'أصناف طازجة',
        'سائق محترم',
        'تغليف ممتاز',
      ]),
      driverIssueReasons: parseList(json['driver_issue_reasons'], const [
        'العميل لا يجيب على الاتصال',
        'العنوان غير واضح / غير دقيق',
        'عطل مفاجئ في المركبة',
        'صنف تالف أثناء النقل',
      ]),
      coveredDistrictsRaw: json['covered_districts']?.toString(),
    );
  }

  bool isFreeDelivery(double subtotal) {
    return freeDeliveryThreshold > 0 && subtotal >= freeDeliveryThreshold;
  }

  double calculateActualDeliveryFee(double subtotal) {
    if (isFreeDelivery(subtotal)) {
      return 0.0;
    }
    return deliveryFee;
  }
}
