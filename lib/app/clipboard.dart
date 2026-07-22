import 'dart:async';

import 'package:flutter/services.dart';

/// Copies [value] to the clipboard and returns a [Timer] that will wipe it
/// after [clearAfter] — but only if the clipboard still holds [value], so we
/// never clobber something the user copied in the meantime.
///
/// Callers should keep the returned timer and cancel it on dispose or before
/// scheduling a new one. A non-positive [clearAfter] disables auto-clear.
Future<Timer?> copyWithAutoClear(String value, Duration clearAfter) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (clearAfter <= Duration.zero) return null;
  return Timer(clearAfter, () async {
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == value) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  });
}
