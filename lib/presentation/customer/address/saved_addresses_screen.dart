import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:toastification/toastification.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/saved_address_model.dart';
import '../../../data/services/osm_map_service.dart';
import '../../../data/services/saved_addresses_service.dart';

class SavedAddressesScreen extends StatefulWidget {
  final bool isSelectMode;
  final Function(SavedAddressModel address)? onSelected;

  const SavedAddressesScreen({
    super.key,
    this.isSelectMode = false,
    this.onSelected,
  });

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  List<SavedAddressModel> _addresses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    setState(() => _isLoading = true);
    final list = await SavedAddressesService.instance.getAddresses();
    if (mounted) {
      setState(() {
        _addresses = list;
        _isLoading = false;
      });
    }
  }

  void _showAddOrEditDialog([SavedAddressModel? existing]) {
    final titleController = TextEditingController(text: existing?.title ?? 'المنزل');
    final addressController = TextEditingController(text: existing?.fullAddress ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    final searchController = TextEditingController();
    double lat = existing?.latitude ?? 21.7645;
    double lng = existing?.longitude ?? 39.1234;

    List<PlaceSearchResult> searchResults = [];
    bool isSearching = false;
    bool isLocating = false;
    Timer? searchDebounce;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
                ),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            existing == null ? 'إضافة عنوان جديد' : 'تعديل العنوان',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            onPressed: () {
                              searchDebounce?.cancel();
                              Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Quick Tag Choice Chips
                      const Text('نوع العنوان:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: ['المنزل', 'العمل', 'استراحة', 'أخرى'].map((t) {
                          final isSel = titleController.text == t;
                          return ChoiceChip(
                            label: Text(t),
                            selected: isSel,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: isSel ? Colors.white : (isDark ? Colors.white70 : AppColors.lightText),
                              fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              if (val) {
                                setSheetState(() => titleController.text = t);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Live Place Search Box
                      TextField(
                        controller: searchController,
                        onChanged: (val) {
                          searchDebounce?.cancel();
                          if (val.trim().isEmpty) {
                            setSheetState(() {
                              searchResults = [];
                              isSearching = false;
                            });
                            return;
                          }
                          setSheetState(() => isSearching = true);
                          searchDebounce = Timer(const Duration(milliseconds: 400), () async {
                            final results = await OsmMapService.searchPlaces(val);
                            setSheetState(() {
                              searchResults = results;
                              isSearching = false;
                            });
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'ابحث عن حي، شارع أو معلم لاختياره فوراً...',
                          prefixIcon: const Icon(Iconsax.search_normal_1, size: 18, color: AppColors.primary),
                          suffixIcon: isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                  ),
                                )
                              : searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 16),
                                      onPressed: () {
                                        searchController.clear();
                                        setSheetState(() => searchResults = []);
                                      },
                                    )
                                  : null,
                          filled: true,
                          fillColor: isDark ? AppColors.darkBg : AppColors.lightSecondary,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),

                      // Search Suggestions Dropdown
                      if (searchResults.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          constraints: const BoxConstraints(maxHeight: 180),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkBg : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            ),
                            boxShadow: const [AppColors.cardShadow],
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: searchResults.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder.withValues(alpha: 0.5),
                            ),
                            itemBuilder: (context, idx) {
                              final item = searchResults[idx];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Iconsax.location, size: 16, color: AppColors.primary),
                                title: Text(item.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                subtitle: item.subtitle != null
                                    ? Text(item.subtitle!, style: const TextStyle(fontSize: 11))
                                    : null,
                                onTap: () {
                                  lat = item.lat;
                                  lng = item.lng;
                                  final chosen = item.subtitle != null
                                      ? '${item.title}، ${item.subtitle}'
                                      : item.title;
                                  setSheetState(() {
                                    addressController.text = chosen;
                                    searchResults = [];
                                    searchController.clear();
                                  });
                                },
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 10),

                      // Quick GPS Pin Button
                      OutlinedButton.icon(
                        onPressed: isLocating
                            ? null
                            : () async {
                                setSheetState(() => isLocating = true);
                                try {
                                  bool serviceEnabled = false;
                                  try {
                                    serviceEnabled = await Geolocator.isLocationServiceEnabled();
                                  } catch (_) {}

                                  LocationPermission permission = await Geolocator.checkPermission();
                                  if (permission == LocationPermission.denied) {
                                    permission = await Geolocator.requestPermission();
                                  }

                                  if (!serviceEnabled) {
                                    Position? cached = await Geolocator.getLastKnownPosition();
                                    if (cached != null) {
                                      lat = cached.latitude;
                                      lng = cached.longitude;
                                      final cachedName = await OsmMapService.reverseGeocode(lat: lat, lng: lng);
                                      setSheetState(() => addressController.text = cachedName);
                                      setSheetState(() => isLocating = false);
                                      return;
                                    }

                                    if (mounted) {
                                      toastification.show(
                                        context: context,
                                        title: const Text('يرجى تفعيل GPS من شريط الهاتف لتحديد موقعك بدقة'),
                                        type: ToastificationType.warning,
                                        autoCloseDuration: const Duration(seconds: 4),
                                        showProgressBar: true,
                                      );
                                    }
                                    // Default Obhur center
                                    lat = 21.7583;
                                    lng = 39.1332;
                                    final defName = await OsmMapService.reverseGeocode(lat: lat, lng: lng);
                                    setSheetState(() => addressController.text = defName);
                                    setSheetState(() => isLocating = false);
                                    return;
                                  }

                                  Position? pos = await Geolocator.getLastKnownPosition();
                                  if (pos != null) {
                                    lat = pos.latitude;
                                    lng = pos.longitude;
                                    final cachedName = await OsmMapService.reverseGeocode(lat: lat, lng: lng);
                                    setSheetState(() => addressController.text = cachedName);
                                  }

                                  try {
                                    final fresh = await Geolocator.getCurrentPosition(
                                      locationSettings: const LocationSettings(
                                        accuracy: LocationAccuracy.medium,
                                        timeLimit: Duration(seconds: 12),
                                      ),
                                    );
                                    pos = fresh;
                                    lat = pos.latitude;
                                    lng = pos.longitude;
                                    final realName = await OsmMapService.reverseGeocode(lat: lat, lng: lng);
                                    setSheetState(() => addressController.text = realName);
                                  } catch (_) {
                                    if (pos == null) rethrow;
                                  }
                                  setSheetState(() => isLocating = false);
                                } catch (e) {
                                  setSheetState(() => isLocating = false);
                                }
                              },
                        icon: isLocating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                              )
                            : const Icon(Icons.my_location_rounded, size: 16),
                        label: Text(
                          isLocating ? 'جاري التقاط موقع GPS...' : 'تحديد بموقعي الحالي (GPS)',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Address Field
                      TextFormField(
                        controller: addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'العنوان المحدد (الشارع، رقم المبنى، الحي)',
                          prefixIcon: Icon(Iconsax.location),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesController,
                        decoration: const InputDecoration(
                          labelText: 'ملاحظات إضافية للسائق (اختياري)',
                          prefixIcon: Icon(Iconsax.note_text),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (addressController.text.trim().length < 3) {
                            toastification.show(
                              context: context,
                              title: const Text('يرجى إدخال تفاصيل العنوان'),
                              type: ToastificationType.warning,
                              autoCloseDuration: const Duration(seconds: 3),
                              showProgressBar: true,
                            );
                            return;
                          }

                          final newAddress = SavedAddressModel(
                            id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                            title: titleController.text.trim().isEmpty ? 'عنوان' : titleController.text.trim(),
                            fullAddress: addressController.text.trim(),
                            latitude: lat,
                            longitude: lng,
                            notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                            isDefault: existing?.isDefault ?? (_addresses.isEmpty),
                          );

                          await SavedAddressesService.instance.saveAddress(newAddress);
                          searchDebounce?.cancel();
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (!mounted) return;
                          _loadAddresses();
                          toastification.show(
                            context: context,
                            title: const Text('تم حفظ العنوان بنجاح!'),
                            type: ToastificationType.success,
                            autoCloseDuration: const Duration(seconds: 3),
                            showProgressBar: true,
                          );
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: Text(existing == null ? 'حفظ العنوان الجديد' : 'تحديث العنوان'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ],
                  ),
                ),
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

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        title: Text(widget.isSelectMode ? 'اختيار عنوان التوصيل' : 'عناويني المحفوظة'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOrEditDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Iconsax.add),
        label: const Text('إضافة عنوان جديد'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _addresses.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Iconsax.location_slash,
                          size: 64,
                          color: AppColors.lightMutedText.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'لا توجد عناوين محفوظة حالياً',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'أضف عنوان منزلك أو عملك ليسهل عليك تحديد موقع التوصيل بنقرة واحدة.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.lightMutedText, fontSize: 13),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () => _showAddOrEditDialog(),
                          icon: const Icon(Iconsax.add),
                          label: const Text('إضافة أول عنوان'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _addresses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = _addresses[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: item.isDefault
                              ? AppColors.primary
                              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          width: item.isDefault ? 1.5 : 1,
                        ),
                        boxShadow: const [AppColors.cardShadow],
                      ),
                      child: InkWell(
                        onTap: () {
                          if (widget.isSelectMode && widget.onSelected != null) {
                            widget.onSelected!(item);
                            Navigator.pop(context);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    item.title.contains('عمل')
                                        ? Iconsax.briefcase
                                        : item.title.contains('منزل') || item.title.contains('بيت')
                                            ? Iconsax.home
                                            : Iconsax.location,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (item.isDefault)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'الافتراضي',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert, size: 20),
                                    onSelected: (val) async {
                                      if (val == 'default') {
                                        await SavedAddressesService.instance.setDefaultAddress(item.id);
                                        _loadAddresses();
                                      } else if (val == 'edit') {
                                        _showAddOrEditDialog(item);
                                      } else if (val == 'delete') {
                                        await SavedAddressesService.instance.deleteAddress(item.id);
                                        _loadAddresses();
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (!item.isDefault)
                                        const PopupMenuItem(
                                          value: 'default',
                                          child: Text('تعيين كافتراضي'),
                                        ),
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Text('تعديل'),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('حذف', style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.fullAddress,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.white70 : AppColors.lightText,
                                ),
                              ),
                              if (item.notes != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'ملاحظات: ${item.notes}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.lightMutedText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
