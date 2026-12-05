import 'package:deduzai/core/database/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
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

  FilterFavoritesCompanion makeFavorite({
    required String id,
    required String nome,
    required DateTime criadoEm,
  }) {
    return FilterFavoritesCompanion.insert(
      id: id,
      nome: nome,
      categorias: const Value('["saude"]'),
      comComprovante: const Value(true),
      criadoEm: criadoEm,
      atualizadoEm: criadoEm,
    );
  }

  group('FilterFavoriteDao', () {
    test('insert, count, and watchAll order by criadoEm desc', () async {
      expect(await db.filterFavoriteDao.count(), 0);

      await db.filterFavoriteDao.insert(
        makeFavorite(
          id: 'f1',
          nome: 'Mais antigo',
          criadoEm: DateTime(2025, 1, 10),
        ),
      );
      await db.filterFavoriteDao.insert(
        makeFavorite(
          id: 'f2',
          nome: 'Mais recente',
          criadoEm: DateTime(2025, 3, 20),
        ),
      );

      expect(await db.filterFavoriteDao.count(), 2);
      final watched = await db.filterFavoriteDao.watchAll().first;
      expect(watched.map((f) => f.id), ['f2', 'f1']);
    });

    test('updateName updates nome and atualizadoEm', () async {
      final created = DateTime(2025, 1, 10);
      await db.filterFavoriteDao.insert(
        makeFavorite(id: 'f1', nome: 'Saúde 2025', criadoEm: created),
      );

      await db.filterFavoriteDao.updateName('f1', 'Saúde Completo');

      final item = (await db.filterFavoriteDao.watchAll().first).single;
      expect(item.nome, 'Saúde Completo');
      expect(item.atualizadoEm.isAfter(created), isTrue);
    });

    test('softDelete removes favorite and decrements count', () async {
      await db.filterFavoriteDao.insert(
        makeFavorite(id: 'f1', nome: 'A', criadoEm: DateTime(2025, 1, 10)),
      );
      await db.filterFavoriteDao.insert(
        makeFavorite(id: 'f2', nome: 'B', criadoEm: DateTime(2025, 1, 11)),
      );

      await db.filterFavoriteDao.softDelete('f1');

      expect(await db.filterFavoriteDao.count(), 1);
      final remaining = await db.filterFavoriteDao.watchAll().first;
      expect(remaining.map((f) => f.id), ['f2']);
    });
  });
}
