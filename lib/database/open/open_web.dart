import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

String _used = '?';
String storageName() => _used;

QueryExecutor openExecutor() => LazyDatabase(() async {
      final result = await WasmDatabase.open(
        databaseName: 'tajer',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
      );
      _used = result.chosenImplementation.name;
      return result.resolvedExecutor;
    });
