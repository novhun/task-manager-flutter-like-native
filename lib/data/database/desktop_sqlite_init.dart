import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _desktopSqliteInitialized = false;

/// Initializes `sqflite_common_ffi` on Windows and Linux desktop targets.
Future<void> ensureDesktopSqliteInitialized() async {
  if (kIsWeb || _desktopSqliteInitialized) return;
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _desktopSqliteInitialized = true;
  }
}

/// Resolves a writable local SQLite database path across mobile and desktop OSes.
Future<String> resolveLocalDatabasePath(String fileName) async {
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    await ensureDesktopSqliteInitialized();
    final supportDir = await getApplicationSupportDirectory();
    await supportDir.create(recursive: true);
    return p.join(supportDir.path, fileName);
  }
  final dir = await getDatabasesPath();
  return p.join(dir, fileName);
}
