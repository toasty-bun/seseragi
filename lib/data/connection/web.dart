import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Opens the journal inside the browser (SQLite compiled to WebAssembly,
/// stored in the browser's own storage for this site).
///
/// `sqlite3.wasm` and `drift_worker.js` are served from the `web/` folder.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: 'seseragi',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  });
}
