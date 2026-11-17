import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class BannerItem {
  final String imagePath;
  final String badge;
  final String title;
  final String subtitle;
  final String? categorySlug;
  final bool filterOffers;

  const BannerItem({
    required this.imagePath,
    required this.badge,
    required this.title,
    required this.subtitle,
    this.categorySlug,
    this.filterOffers = false,
  });
}

class PromotionalCarousel extends StatefulWidget {
  final Function(String categorySlug)? onCategorySelected;
  final VoidCallback? onOffersSelected;

  const PromotionalCarousel({
    super.key,
    this.onCategorySelected,
    this.onOffersSelected,
  });

  @override
  State<PromotionalCarousel> createState() => _PromotionalCarouselState();
}

class _PromotionalCarouselState extends State<PromotionalCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;
  Timer? _autoPlayTimer;

  static const List<BannerItem> _banners = [
    BannerItem(
      imagePath: 'assets/images/banners/banner_bakery.jpg',
      badge: 'طازج يومياً',
      title: 'أشهى مخبوزات وحلويات درة أبحر',
      subtitle: 'كرواسون فرنسي وخبز طازج من الفرن لبابك',
      categorySlug: 'bakery',
    ),
    BannerItem(
      imagePath: 'assets/images/banners/banner_delivery.jpg',
      badge: 'توصيل سريع',
      title: 'توصيل سريع ومباشر داخل أبحر',
      subtitle: 'أسطول مخصص يغطي أبحر الشمالية والجنوبية',
    ),
    BannerItem(
      imagePath: 'assets/images/banners/banner_offers.jpg',
      badge: 'عروض التوفير الأسبوعية',
      title: 'توفير حقيقي على مقاضيك اليومية',
      subtitle: 'خصومات مميزة على الألبان والتموين والأساسيات',
      filterOffers: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextIndex = (_currentIndex + 1) % _banners.length;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleBannerTap(BannerItem banner) {
    if (banner.categorySlug != null && widget.onCategorySelected != null) {
      widget.onCategorySelected!(banner.categorySlug!);
    } else if (banner.filterOffers && widget.onOffersSelected != null) {
      widget.onOffersSelected!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 185,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _banners.length,
            onPageChanged: (idx) {
              setState(() {
                _currentIndex = idx;
              });
            },
            itemBuilder: (context, index) {
              final banner = _banners[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => _handleBannerTap(banner),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Background Banner Image
                        Image.asset(
                          banner.imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryDeep],
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                              ),
                            ),
                          ),
                        ),

                        // Gradient Scrim for readable text
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.15),
                                Colors.black.withValues(alpha: 0.78),
                              ],
                              stops: const [0.35, 1.0],
                            ),
                          ),
                        ),

                        // Content Overlay
                        Positioned(
                          bottom: 16,
                          right: 16,
                          left: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  banner.badge,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Title
                              Text(
                                banner.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(color: Colors.black87, blurRadius: 6),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),

                              // Subtitle
                              Text(
                                banner.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  shadows: const [
                                    Shadow(color: Colors.black54, blurRadius: 4),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Dots Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final isActive = i == _currentIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}
