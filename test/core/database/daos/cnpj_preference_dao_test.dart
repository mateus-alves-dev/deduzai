import 'package:deduzai/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('CnpjPreferenceDao', () {
    test('getByKey returns null when absent and row after upsert', () async {
      expect(await db.cnpjPreferenceDao.getByKey('12345678000190'), isNull);

      await db.cnpjPreferenceDao.upsert(
        '12345678000190',
        'saude',
        beneficiario: 'Clínica Vida',
        cnaeDescricao: 'Atividades de atenção ambulatorial',
      );

      final pref = await db.cnpjPreferenceDao.getByKey('12345678000190');
      expect(pref, isNotNull);
      expect(pref!.category, 'saude');
      expect(pref.beneficiario, 'Clínica Vida');
      expect(pref.cnaeDescricao, 'Atividades de atenção ambulatorial');
    });

    test('upsert updates existing row on CNPJ conflict', () async {
      await db.cnpjPreferenceDao.upsert(
        '12345678000190',
        'saude',
        beneficiario: 'Antigo Nome',
        cnaeDescricao: 'Descrição 1',
      );

      await db.cnpjPreferenceDao.upsert(
        '12345678000190',
        'educacao',
        beneficiario: 'Novo Nome',
        cnaeDescricao: 'Descrição 2',
      );

      final pref = await db.cnpjPreferenceDao.getByKey('12345678000190');
      expect(pref, isNotNull);
      expect(pref!.category, 'educacao');
      expect(pref.beneficiario, 'Novo Nome');
      expect(pref.cnaeDescricao, 'Descrição 2');
    });
  });
}
