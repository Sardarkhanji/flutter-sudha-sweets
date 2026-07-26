import 'package:flutter/material.dart';

/// Application color palette.
class AppColors {
  const AppColors._();

  // ── Brand Colors ──────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1B5E20);      // Deep green — restaurant
  static const Color primaryLight = Color(0xFF4CAF50);
  static const Color primaryDark = Color(0xFF0D3311);
  static const Color secondary = Color(0xFFFF6F00);     // Amber — accent
  static const Color secondaryLight = Color(0xFFFFB74D);

  // ── Semantic Colors ───────────────────────────────────────────────────
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF57C00);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF1565C0);

  // ── Ledger Colors ─────────────────────────────────────────────────────
  static const Color debit = Color(0xFFC62828);     // Red for debit
  static const Color credit = Color(0xFF2E7D32);    // Green for credit

  // ── Invoice Status Colors ─────────────────────────────────────────────
  static const Color statusDraft = Color(0xFF757575);
  static const Color statusIssued = Color(0xFF1565C0);
  static const Color statusPartiallyPaid = Color(0xFFF57C00);
  static const Color statusPaid = Color(0xFF2E7D32);
  static const Color statusCancelled = Color(0xFFC62828);
  static const Color statusOverdue = Color(0xFFAD1457);

  // ── Surface Colors ────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
}
