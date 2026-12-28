import 'package:flutter/material.dart';
import 'app_database.dart';
import 'open_database.dart';
import 'order_rules.dart';

AppDatabase? _db;

/// المخزن الوحيد الذي تستعمله كل الشاشات.
AppDatabase get appDb => _db ??= openAppDatabase();

/// لا يعرض التطبيق إلا بعد فتح المخزن.
class DatabaseGate extends StatefulWidget {
  const DatabaseGate({super.key, required this.child});

  final Widget child;

  @override
  State<DatabaseGate> createState() => _DatabaseGateState();
}

class _DatabaseGateState extends State<DatabaseGate>
    with WidgetsBindingObserver {
  bool _ready = false;
  bool _purging = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _ready) _purgeOnResume();
  }

  Future<void> _open() async {
    try {
      await appDb
          .autoPurge(DateTime.now())
          .timeout(const Duration(seconds: 30));
      await appDb.ensureFirstBatch().timeout(const Duration(seconds: 30));
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _purgeOnResume() async {
    if (_purging) return;
    _purging = true;
    try {
      await appDb.autoPurge(DateTime.now());
    } catch (e) {
      debugPrint('autoPurge: $e');
    } finally {
      _purging = false;
    }
  }

  void _retry() {
    _db?.close().catchError((_) {});
    _db = null;
    setState(() => _error = null);
    _open();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;
    final error = _error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: error == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'تعذر فتح مخزن البيانات',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Text(error, textDirection: TextDirection.ltr),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _retry,
                        child: const Text('حاول مرة ثانية'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
