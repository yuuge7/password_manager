import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Application documents path + vault file location (initialized in [init]).
class VaultPaths {
  VaultPaths._();

  static String? _vaultFilePath;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _vaultFilePath = p.join(dir.path, 'vault.enc');
  }

  static String get vaultFilePath {
    final path = _vaultFilePath;
    if (path == null) {
      throw StateError('VaultPaths.init() must be called before runApp');
    }
    return path;
  }

  static bool get vaultExists => File(vaultFilePath).existsSync();
}
