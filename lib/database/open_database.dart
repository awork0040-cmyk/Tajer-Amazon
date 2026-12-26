import 'app_database.dart';
import 'open/open_native.dart'
    if (dart.library.js_interop) 'open/open_web.dart';

export 'open/open_native.dart'
    if (dart.library.js_interop) 'open/open_web.dart' show storageName;

AppDatabase openAppDatabase() => AppDatabase(openExecutor());
