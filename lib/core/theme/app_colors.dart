import 'package:flutter/material.dart';

/// Professional Blue theme palette for Durra Abhar Supermarket
class AppColors {
  AppColors._();

  // ─── Brand Blue ────────────────────────────────────
  static const Color primary = Color(0xFF1565C0);
  static const Color primaryDark = Color(0xFF64B5F6);
  static const Color primaryLight = Color(0xFFE3F2FD);
  static const Color primaryDeep = Color(0xFF0D47A1);

  // ─── Light Mode ────────────────────────────────────
  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightMutedText = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFCBD5E1); // Slate 300 - high definition contrast
  static const Color lightSecondary = Color(0xFFF1F5F9);
  static const Color lightSecondaryText = Color(0xFF334155);
  static const Color lightAccent = Color(0xFFFFF8E1);
  static const Color lightAccentText = Color(0xFF8A6D0B);
  static const Color lightDivider = Color(0xFFE2E8F0);
  static const Color lightInputBg = Color(0xFFF8FAFC);

  // ─── Dark Mode ─────────────────────────────────────
  static const Color darkBg = Color(0xFF0F1119);
  static const Color darkCard = Color(0xFF181B28);
  static const Color darkText = Color(0xFFE8ECF4);
  static const Color darkMutedText = Color(0xFF8A92A8);
  static const Color darkBorder = Color(0xFF2A2E3F);
  static const Color darkSecondary = Color(0xFF1D2133);
  static const Color darkSecondaryText = Color(0xFFCCD3E8);
  static const Color darkAccent = Color(0xFF2C2A1A);
  static const Color darkAccentText = Color(0xFFF8D58A);
  static const Color darkInputBg = Color(0xFF1D2030);

  // ─── Semantic ──────────────────────────────────────
  static const Color destructive = Color(0xFFEF4444);
  static const Color error = Color(0xFFEF4444);
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color accentGold = Color(0xFFD97706);
  static const Color success = Color(0xFF10B981);
  static const Color info = Color(0xFF3B82F6);
  static const Color discountBadge = Color(0xFFEF4444);
  static const Color orange = Color(0xFFF97316);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color teal = Color(0xFF14B8A6);

  // ─── Status Colors ─────────────────────────────────
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusPreparing = Color(0xFF8B5CF6);
  static const Color statusReady = Color(0xFF3B82F6);
  static const Color statusDelivered = Color(0xFF10B981);
  static const Color statusCancelled = Color(0xFFEF4444);
  static const Color statusOnTheWay = Color(0xFF06B6D4);

  // ─── Shadows ───────────────────────────────────────
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x0A1A1F36),
    blurRadius: 20,
    offset: Offset(0, 4),
    spreadRadius: 0,
  );

  static const BoxShadow elevatedShadow = BoxShadow(
    color: Color(0x151565C0),
    blurRadius: 32,
    offset: Offset(0, 12),
    spreadRadius: -4,
  );

  static const BoxShadow floatingShadow = BoxShadow(
    color: Color(0x251565C0),
    blurRadius: 28,
    offset: Offset(0, 10),
    spreadRadius: -2,
  );

  static const BoxShadow navShadow = BoxShadow(
    color: Color(0x0A1A1F36),
    blurRadius: 24,
    offset: Offset(0, -4),
    spreadRadius: 0,
  );
}
