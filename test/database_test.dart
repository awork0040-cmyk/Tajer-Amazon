import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/database/app_database.dart';
import '../lib/models/operation_model.dart';

OperationsCompanion _op(String id, String serial, DateTime at) =>
    OperationsCompanion.insert(
      id: id,
      serial: serial,
      customerId: 'c1',
      customerName: 'أحمد علي',
      amount: 25000,
      status: OperationStatus.unconfirmed,
      createdAt: at,
      orderIndex: 1,
      newGroupKey: const Value('g1'),
    );

void main() {
  test('database saves, reopens and stays consistent', () async {
    final dir = Directory(Platform.environment['HOME']!)
        .createTempSync('tajer_db_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');
    final stamp = DateTime(2026, 12, 23, 15, 30, 45, 123, 456);

    var db = AppDatabase(NativeDatabase(file));
    await db.into(db.operations).insert(_op('op1', 'TA1-1', stamp));
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(() => db.close());

    final saved = await db.select(db.operations).getSingle();
    expect(saved.customerName, 'أحمد علي');
    expect(saved.amount, 25000);
    expect(saved.status, OperationStatus.unconfirmed);
    expect(saved.createdAt, stamp);

    await expectLater(
      db.into(db.operations).insert(_op('op2', 'TA1-1', stamp)),
      throwsA(anything),
    );

    await expectLater(
      db.transaction(() async {
        await db.into(db.operations).insert(_op('op3', 'TA1-3', stamp));
        throw StateError('stop in the middle');
      }),
      throwsStateError,
    );
    expect((await db.select(db.operations).get()).length, 1);
  });
}
