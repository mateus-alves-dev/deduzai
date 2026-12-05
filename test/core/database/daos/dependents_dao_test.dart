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

  DependentsCompanion makeDependent({
    required String id,
    required String name,
    String relationship = 'filho',
    DateTime? birthDate,
  }) {
    final now = DateTime(2025, 6, 15);
    return DependentsCompanion.insert(
      id: id,
      name: name,
      relationship: relationship,
      birthDate: birthDate ?? DateTime(2015, 3, 10),
      createdAt: now,
    );
  }

  group('DependentsDao', () {
    test('insertDependent, getAll, getById, and watchAll order by name asc',
        () async {
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd2', name: 'Carlos'),
      );
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd1', name: 'Ana'),
      );
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd3', name: 'Bruno'),
      );

      final watched = await db.dependentsDao.watchAll().first;
      expect(watched.map((d) => d.name), ['Ana', 'Bruno', 'Carlos']);

      final all = await db.dependentsDao.getAll();
      expect(all, hasLength(3));

      final byId = await db.dependentsDao.getById('d1');
      expect(byId?.name, 'Ana');
      expect(await db.dependentsDao.getById('missing'), isNull);
    });

    test('updateDependent replaces fields', () async {
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd1', name: 'Ana'),
      );
      final existing = (await db.dependentsDao.getById('d1'))!;

      final updated = await db.dependentsDao.updateDependent(
        existing
            .copyWith(
              name: 'Ana Clara',
              relationship: 'conjuge',
              updatedAt: Value(DateTime(2025, 6, 20)),
            )
            .toCompanion(true),
      );

      expect(updated, isTrue);
      final reloaded = (await db.dependentsDao.getById('d1'))!;
      expect(reloaded.name, 'Ana Clara');
      expect(reloaded.relationship, 'conjuge');
      expect(reloaded.updatedAt, isNotNull);
    });

    test('softDelete excludes dependent from queries and active counts',
        () async {
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd1', name: 'Ana'),
      );
      await db.dependentsDao.insertDependent(
        makeDependent(id: 'd2', name: 'Bruno'),
      );

      expect(await db.dependentsDao.getActiveCount(), 2);
      expect(await db.dependentsDao.watchActiveCount().first, 2);

      await db.dependentsDao.softDelete('d1');

      expect(await db.dependentsDao.getById('d1'), isNull);
      expect((await db.dependentsDao.getAll()).map((d) => d.id), ['d2']);
      expect(
        (await db.dependentsDao.watchAll().first).map((d) => d.id),
        ['d2'],
      );
      expect(await db.dependentsDao.getActiveCount(), 1);
      expect(await db.dependentsDao.watchActiveCount().first, 1);
    });

    test(
      'getAllIncludingDeleted and watchAllIncludingDeleted retain soft-deleted '
      'dependents ordered by name asc',
      () async {
        await db.dependentsDao.insertDependent(
          makeDependent(id: 'd2', name: 'Carlos'),
        );
        await db.dependentsDao.insertDependent(
          makeDependent(id: 'd1', name: 'Ana'),
        );
        await db.dependentsDao.insertDependent(
          makeDependent(id: 'd3', name: 'Bruno'),
        );

        await db.dependentsDao.softDelete('d1');

        final allInc = await db.dependentsDao.getAllIncludingDeleted();
        expect(allInc.map((d) => d.name), ['Ana', 'Bruno', 'Carlos']);
        expect(allInc.first.deletedAt, isNotNull);
        expect(allInc[1].deletedAt, isNull);

        final watchedInc =
            await db.dependentsDao.watchAllIncludingDeleted().first;
        expect(watchedInc.map((d) => d.id), ['d1', 'd3', 'd2']);
        expect(watchedInc.map((d) => d.name), ['Ana', 'Bruno', 'Carlos']);
      },
    );
  });
}
