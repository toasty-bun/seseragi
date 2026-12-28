import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import '../../services/data_directory.dart';

/// Opens the journal's SQLite file in the app's data folder.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await appDataDirectory();
    final file = File(p.join(dbFolder.path, databaseFileName));
    return NativeDatabase.createInBackground(file);
  });
}
