import 'package:flutter/services.dart';

void hapticLight() => HapticFeedback.lightImpact();

void hapticMedium() => HapticFeedback.mediumImpact();

void hapticSuccess() {
  HapticFeedback.mediumImpact();
  Future<void>.delayed(const Duration(milliseconds: 40), HapticFeedback.selectionClick);
}

void hapticError() => HapticFeedback.heavyImpact();
