import 'package:flutter/material.dart';

/// Lightweight strength estimate (length + character classes). Not a crypto audit.
class PasswordStrength {
  PasswordStrength._();

  static double score01(String password) {
    if (password.isEmpty) return 0;
    var classes = 0;
    if (RegExp(r'[a-z]').hasMatch(password)) classes++;
    if (RegExp(r'[A-Z]').hasMatch(password)) classes++;
    if (RegExp(r'\d').hasMatch(password)) classes++;
    if (RegExp(r'[^a-zA-Z\d]').hasMatch(password)) classes++;

    final lengthScore = (password.length / 24).clamp(0.0, 1.0);
    final classScore = (classes / 4.0).clamp(0.0, 1.0);
    final combined = (lengthScore * 0.55 + classScore * 0.45);
    return combined.clamp(0.0, 1.0);
  }

  static String label(double score01) {
    if (score01 < 0.25) return 'Weak';
    if (score01 < 0.5) return 'Fair';
    if (score01 < 0.75) return 'Good';
    return 'Strong';
  }

  static Color color(BuildContext context, double score01) {
    final scheme = Theme.of(context).colorScheme;
    if (score01 < 0.25) return scheme.error;
    if (score01 < 0.5) return scheme.tertiary;
    if (score01 < 0.75) return scheme.secondary;
    return scheme.primary;
  }
}

class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.strength});

  final double strength;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = PasswordStrength.label(strength);
    final color = PasswordStrength.color(context, strength);

    return Semantics(
      label: 'Password strength: $label',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Strength',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: strength.clamp(0.0, 1.0)),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return Stack(
                      children: [
                        Container(height: 8, width: w, color: scheme.surfaceContainerHighest),
                        Container(
                          height: 8,
                          width: w * value,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [color.withValues(alpha: 0.55), color],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
