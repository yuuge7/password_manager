import 'package:flutter/material.dart';

/// Brand and semantic accents used on top of dynamic [ColorScheme].
class VaultBrand {
  VaultBrand._();

  static const Color seed = Color(0xFF00B8D9);

  /// Extra-dark surfaces for unlock / sensitive flows (overlay on dark theme).
  static const Color securityBackground = Color(0xFF060608);
  static const Color securitySurface = Color(0xFF0C0C0F);

  static Color glassBorder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return scheme.outlineVariant.withValues(alpha: 0.35);
  }

  static List<Color> primaryGradient(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return [c.primary, c.tertiary];
  }
}
