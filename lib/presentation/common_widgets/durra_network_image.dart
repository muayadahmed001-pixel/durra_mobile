import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';

class DurraNetworkImage extends StatefulWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final String? fallbackAsset;

  const DurraNetworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.memCacheWidth = 400,
    this.memCacheHeight = 400,
    this.fallbackAsset,
  });

  @override
  State<DurraNetworkImage> createState() => _DurraNetworkImageState();
}

class _DurraNetworkImageState extends State<DurraNetworkImage> {
  bool _useFallback = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedUrl = AppConstants.resolveImageUrl(widget.imageUrl);

    if (resolvedUrl.isEmpty) {
      return _buildPlaceholder(isDark);
    }

    Widget content;

    if (_useFallback) {
      content = Image.network(
        resolvedUrl,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        headers: const {
          if (!kIsWeb)
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile',
        },
        errorBuilder: (_, __, ___) => _buildPlaceholder(isDark),
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return _buildShimmer(isDark);
        },
      );
    } else {
      content = CachedNetworkImage(
        imageUrl: resolvedUrl,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        memCacheWidth: widget.memCacheWidth,
        memCacheHeight: widget.memCacheHeight,
        httpHeaders: const {
          if (!kIsWeb)
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile',
        },
        placeholder: (_, __) => _buildShimmer(isDark),
        errorWidget: (_, __, ___) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_useFallback) {
              setState(() => _useFallback = true);
            }
          });
          return _buildPlaceholder(isDark);
        },
      );
    }

    if (widget.borderRadius != null) {
      content = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: content,
      );
    }

    return content;
  }

  Widget _buildShimmer(bool isDark) {
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1E2333) : const Color(0xFFE8EEF5),
      highlightColor: isDark ? const Color(0xFF282F45) : const Color(0xFFF5F8FC),
      child: Container(
        width: widget.width,
        height: widget.height,
        color: Colors.white,
      ),
    );
  }

  Widget _buildPlaceholder(bool isDark) {
    if (widget.fallbackAsset != null) {
      return ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: Image.asset(
          widget.fallbackAsset!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (_, __, ___) => _buildDefaultPlaceholder(isDark),
        ),
      );
    }
    return _buildDefaultPlaceholder(isDark);
  }

  Widget _buildDefaultPlaceholder(bool isDark) {
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1F30) : const Color(0xFFF1F5F9),
        borderRadius: widget.borderRadius,
      ),
      child: Center(
        child: Image.asset(
          'assets/images/durra_app_logo.png',
          width: (widget.height != null && widget.height! < 80) ? 36 : 64,
          height: (widget.height != null && widget.height! < 80) ? 36 : 64,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Iconsax.shopping_bag,
            size: (widget.height != null && widget.height! < 80) ? 24 : 36,
            color: AppColors.primary.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
