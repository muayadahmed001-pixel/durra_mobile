import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Luxury brand logo for Durra Abhar Supermarket & Bakery
/// Can be rendered as symbol-only or full logo with typography.
class DurraLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool isDark;

  const DurraLogo({
    super.key,
    this.size = 80,
    this.showText = true,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!showText) {
      return _buildEmblem(size);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildEmblem(size),
        const SizedBox(height: 12),
        // Arabic Brand Name
        Text(
          'أسواق ومخابز دُرّة أبحر',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: size * 0.22,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
            color: isDark ? Colors.white : AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 4),
        // Subtitle badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFD54F), Color(0xFFFFA000)],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFA000).withValues(alpha: 0.3),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            'DURRA ABHAR MARKET & BAKERY',
            style: TextStyle(
              fontSize: math.max(9.0, size * 0.1),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: const Color(0xFF0A2540),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmblem(double dimension) {
    final radius = BorderRadius.circular(dimension * 0.24);
    return Container(
      width: dimension,
      height: dimension,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A2540).withValues(alpha: 0.35),
            blurRadius: dimension * 0.18,
            offset: Offset(0, dimension * 0.08),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.5),
          width: math.max(1.5, dimension * 0.02),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/images/durra_app_logo.png',
          width: dimension,
          height: dimension,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackVectorEmblem(dimension),
        ),
      ),
    );
  }

  Widget _buildFallbackVectorEmblem(double dimension) {
    return Container(
      width: dimension,
      height: dimension,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0D47A1),
            Color(0xFF1565C0),
            Color(0xFF1976D2),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background concentric ring
          Container(
            width: dimension * 0.78,
            height: dimension * 0.78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1.5,
              ),
            ),
          ),

          // Central Cart & Pearl Composite
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Glowing Pearl (Durra)
              Container(
                width: dimension * 0.28,
                height: dimension * 0.28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.3),
                    radius: 0.8,
                    colors: [
                      Colors.white,
                      Color(0xFFBBDEFB),
                      Color(0xFF42A5F5),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF64B5F6).withValues(alpha: 0.6),
                      blurRadius: dimension * 0.1,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.auto_awesome,
                    size: dimension * 0.14,
                    color: const Color(0xFFFFD54F),
                  ),
                ),
              ),

              SizedBox(height: dimension * 0.04),

              // Supermarket Cart & Wheat Base
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.eco_rounded,
                    size: dimension * 0.14,
                    color: const Color(0xFFFFD54F),
                  ),
                  Icon(
                    Icons.shopping_basket_rounded,
                    size: dimension * 0.26,
                    color: const Color(0xFFFFE082),
                  ),
                  Transform.flip(
                    flipX: true,
                    child: Icon(
                      Icons.eco_rounded,
                      size: dimension * 0.14,
                      color: const Color(0xFFFFD54F),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
