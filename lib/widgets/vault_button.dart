import 'package:flutter/material.dart';

import '../app/haptics.dart';

enum VaultButtonVariant { primary, secondary, ghost }

class VaultButton extends StatefulWidget {
  const VaultButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = VaultButtonVariant.primary,
    this.icon,
  });

  final String text;
  final VoidCallback onPressed;
  final VaultButtonVariant variant;
  final IconData? icon;

  @override
  State<VaultButton> createState() => _VaultButtonState();
}

class _VaultButtonState extends State<VaultButton> with SingleTickerProviderStateMixin {
  bool _pressed = false;

  void _fire() {
    hapticLight();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final scale = _pressed ? 0.98 : 1.0;

    late BoxDecoration decoration;
    late Color textColor;

    switch (widget.variant) {
      case VaultButtonVariant.primary:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [scheme.primary, scheme.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.28),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        );
        textColor = scheme.onPrimary;
        break;
      case VaultButtonVariant.secondary:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: scheme.surfaceContainerHighest,
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.35)),
        );
        textColor = scheme.primary;
        break;
      case VaultButtonVariant.ghost:
        decoration = BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.35)),
        );
        textColor = scheme.onSurface;
        break;
    }

    return Semantics(
      button: true,
      label: widget.text,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _fire,
        child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: 56,
          decoration: decoration,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: textColor, size: 20),
                const SizedBox(width: 8),
              ],
              Text(
                widget.text,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
