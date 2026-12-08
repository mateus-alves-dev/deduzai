import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDatabase schema migrations', () {
    test('upgrades v1 database to v14 preserving rows and adding schema',
        () async {
      final unixDate = DateTime(2024, 5, 10).millisecondsSinceEpoch ~/ 1000;
      final unixCreated = DateTime(2024, 5, 11).millisecondsSinceEpoch ~/ 1000;

      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb
              ..execute('''
                CREATE TABLE expenses (
                  id TEXT NOT NULL PRIMARY KEY,
                  date INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  amount_in_cents INTEGER NOT NULL,
                  description TEXT NOT NULL,
                  receipt_path TEXT,
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER,
                  deleted_at INTEGER
                )
              ''')
              ..execute('''
                CREATE TABLE receipts (
                  id TEXT NOT NULL PRIMARY KEY,
                  expense_id TEXT NOT NULL REFERENCES expenses (id),
                  local_path TEXT NOT NULL,
                  created_at INTEGER NOT NULL
                )
              ''')
              ..execute(
                '''
                INSERT INTO expenses
                  (id, date, category, amount_in_cents, description, receipt_path, created_at)
                VALUES
                  ('exp-v1', $unixDate, 'saude', 35000, 'Consulta v1', '/v1/r.jpg', $unixCreated)
                ''',
              )
              ..execute(
                '''
                INSERT INTO receipts (id, expense_id, local_path, created_at)
                VALUES ('rec-v1', 'exp-v1', '/v1/r.jpg', $unixCreated)
                ''',
              )
              ..execute('PRAGMA user_version = 1');
          },
        ),
      );
      addTearDown(db.close);

      // Trigger database open & migration.
      final expenses = await db.expenseDao.getAll();

      // Verify schema upgraded to v14.
      final versionRow =
          await db.customSelect('PRAGMA user_version').getSingle();
      expect(versionRow.read<int>('user_version'), 14);

      // Verify pre-existing v1 expense preserved with v2/v3/v12 defaults.
      expect(expenses, hasLength(1));
      final exp = expenses.single;
      expect(exp.id, 'exp-v1');
      expect(exp.category, 'saude');
      expect(exp.amountInCents, 35000);
      expect(exp.description, 'Consulta v1');
      expect(exp.origem, 'MANUAL');
      expect(exp.beneficiario, isNull);
      expect(exp.cnpj, isNull);
      expect(exp.dependentId, isNull);

      // Verify pre-existing v1 receipt preserved with v3 & v14 defaults.
      final receipt = await db.receiptDao.findById('rec-v1');
      expect(receipt, isNotNull);
      expect(receipt!.expenseId, 'exp-v1');
      expect(receipt.localPath, '/v1/r.jpg');
      expect(receipt.mimeType, isNull);
      expect(receipt.tamanhoBytes, isNull);
      expect(receipt.ocrStatus, isNull);
      expect(receipt.sha256, isNull);
      expect(receipt.remoteStoragePath, isNull);
      expect(receipt.syncState, 'local_only');

      // Verify all v2/v3/v6/v7 columns and v4/v5/v8/v9/v11 tables support CRUD.
      await db.expenseDao.insertExpense(
        ExpensesCompanion.insert(
          id: 'exp-v11',
          date: DateTime(2025, 6),
          category: 'educacao',
          amountInCents: 120000,
          description: 'Mensalidade',
          beneficiario: const Value('Colégio Exemplo'),
          cnpj: const Value('11222333000181'),
          origem: const Value('RECORRENTE'),
          createdAt: DateTime(2025, 6),
        ),
      );
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'rec-v11',
          expenseId: 'exp-v11',
          localPath: '/v11/r.jpg',
          mimeType: const Value('image/jpeg'),
          tamanhoBytes: const Value(4096),
          ocrStatus: const Value('done'),
          createdAt: DateTime(2025, 6),
        ),
      );

      // v4 + v6 + v7: cnpj_preferences with beneficiario & cnae_descricao.
      await db.cnpjPreferenceDao.upsert(
        '11222333000181',
        'educacao',
        beneficiario: 'Colégio Exemplo',
        cnaeDescricao: 'Ensino médio',
      );
      final pref = await db.cnpjPreferenceDao.getByKey('11222333000181');
      expect(pref?.beneficiario, 'Colégio Exemplo');
      expect(pref?.cnaeDescricao, 'Ensino médio');

      // v5: app_settings.
      await db.appSettingsDao.setValue('theme_mode', 'dark');
      expect(await db.appSettingsDao.getValue('theme_mode'), 'dark');

      // v8: recurring_expenses.
      await db.recurringExpenseDao.insertRecurringExpense(
        RecurringExpensesCompanion.insert(
          id: 'rec-exp-1',
          description: 'Plano de Saúde',
          amountInCents: 50000,
          category: 'saude',
          frequency: 'mensal',
          referenceDate: DateTime(2025),
          nextDueDate: DateTime(2025, 2),
          createdAt: DateTime(2025),
        ),
      );
      expect(await db.recurringExpenseDao.getById('rec-exp-1'), isNotNull);

      // v9: filter_favorites.
      await db.filterFavoriteDao.insert(
        FilterFavoritesCompanion.insert(
          id: 'fav-1',
          nome: 'Saúde',
          criadoEm: DateTime(2025),
          atualizadoEm: DateTime(2025),
        ),
      );
      expect(await db.filterFavoriteDao.count(), 1);

      // v11: dependents.
      await db.dependentsDao.insertDependent(
        DependentsCompanion.insert(
          id: 'dep-1',
          name: 'Maria',
          relationship: 'filho',
          birthDate: DateTime(2018, 4, 20),
          createdAt: DateTime(2025),
        ),
      );
      expect(await db.dependentsDao.getActiveCount(), 1);

      // v10, v12 & v14: verify all 7 indexes exist in sqlite_master.
      final indexRows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      ).get();
      final indexNames = indexRows.map((r) => r.read<String>('name')).toSet();
      expect(
        indexNames,
        containsAll([
          'idx_expenses_date',
          'idx_expenses_deleted_at',
          'idx_expenses_category',
          'idx_receipts_expense_id',
          'idx_expenses_dependent_id',
          'idx_sync_outbox_entity',
          'idx_sync_outbox_status_retry',
        ]),
      );

      // v14: accountant_link_state, sync_outbox, expense_reviews.
      await db.accountantLinkDao.upsertState(
        const AccountantLinkStateCompanion(
          clientUid: Value('uid-1'),
          activeAccountantId: Value('acc-1'),
          status: Value(AccountantLinkStatusValues.linked),
        ),
      );
      expect(await db.accountantLinkDao.isLinked(), isTrue);

      await db.syncOutboxDao.enqueueCoalesced(
        entityType: 'expense',
        entityId: 'exp-v11',
        operation: 'upsert',
        payloadJson: '{"id":"exp-v11"}',
      );
      expect(await db.syncOutboxDao.getAll(), hasLength(1));

      await db.expenseReviewDao.upsertReview(
        expenseId: 'exp-v11',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: DateTime(2025, 6, 2),
      );
      expect(
        (await db.expenseReviewDao.getByExpenseId('exp-v11'))?.status,
        ExpenseReviewStatusValues.approved,
      );
    });

    test('upgrades intermediate v9 database to v12 idempotently', () async {
      final unixDate = DateTime(2025, 1, 15).millisecondsSinceEpoch ~/ 1000;

      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb
              ..execute('''
                CREATE TABLE expenses (
                  id TEXT NOT NULL PRIMARY KEY,
                  date INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  amount_in_cents INTEGER NOT NULL,
                  description TEXT NOT NULL,
                  receipt_path TEXT,
                  beneficiario TEXT,
                  cnpj TEXT,
                  origem TEXT NOT NULL DEFAULT 'MANUAL',
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER,
                  deleted_at INTEGER
                )
              ''')
              ..execute('''
                CREATE TABLE receipts (
                  id TEXT NOT NULL PRIMARY KEY,
                  expense_id TEXT NOT NULL REFERENCES expenses (id),
                  local_path TEXT NOT NULL,
                  mime_type TEXT,
                  tamanho_bytes INTEGER,
                  ocr_status TEXT,
                  created_at INTEGER NOT NULL
                )
              ''')
              ..execute('''
                CREATE TABLE cnpj_preferences (
                  cnpj TEXT NOT NULL PRIMARY KEY,
                  category TEXT NOT NULL,
                  beneficiario TEXT,
                  cnae_descricao TEXT,
                  updated_at INTEGER NOT NULL
                )
              ''')
              ..execute('''
                CREATE TABLE app_settings (
                  key TEXT NOT NULL PRIMARY KEY,
                  value TEXT NOT NULL
                )
              ''')
              ..execute('''
                CREATE TABLE recurring_expenses (
                  id TEXT NOT NULL PRIMARY KEY,
                  description TEXT NOT NULL,
                  amount_in_cents INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  frequency TEXT NOT NULL,
                  day_of_month INTEGER,
                  reference_date INTEGER NOT NULL,
                  next_due_date INTEGER NOT NULL,
                  beneficiario TEXT,
                  cnpj TEXT,
                  is_active INTEGER NOT NULL DEFAULT 1,
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER,
                  deleted_at INTEGER
                )
              ''')
              ..execute('''
                CREATE TABLE filter_favorites (
                  id TEXT NOT NULL PRIMARY KEY,
                  nome TEXT NOT NULL,
                  categorias TEXT,
                  data_inicio INTEGER,
                  data_fim INTEGER,
                  valor_min INTEGER,
                  valor_max INTEGER,
                  com_comprovante INTEGER,
                  criado_em INTEGER NOT NULL,
                  atualizado_em INTEGER NOT NULL
                )
              ''')
              // Pre-create one v10 index to verify IF NOT EXISTS idempotency.
              ..execute(
                'CREATE INDEX idx_expenses_date ON expenses(date)',
              )
              ..execute(
                '''
                INSERT INTO filter_favorites (id, nome, criado_em, atualizado_em)
                VALUES ('fav-v9', 'Favorito v9', $unixDate, $unixDate)
                ''',
              )
              ..execute('PRAGMA user_version = 9');
          },
        ),
      );
      addTearDown(db.close);

      // Trigger migration and verify existing v9 row preserved.
      expect(await db.filterFavoriteDao.count(), 1);

      final versionRow =
          await db.customSelect('PRAGMA user_version').getSingle();
      expect(versionRow.read<int>('user_version'), 14);

      // Verify v10 & v12 indexes created cleanly.
      final indexRows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      ).get();
      final indexNames = indexRows.map((r) => r.read<String>('name')).toSet();
      expect(
        indexNames,
        containsAll([
          'idx_expenses_date',
          'idx_expenses_deleted_at',
          'idx_expenses_category',
          'idx_receipts_expense_id',
          'idx_expenses_dependent_id',
        ]),
      );

      // Verify v11 dependents table works.
      await db.dependentsDao.insertDependent(
        DependentsCompanion.insert(
          id: 'dep-v11',
          name: 'João',
          relationship: 'filho',
          birthDate: DateTime(2016, 8, 12),
          createdAt: DateTime(2025, 2),
        ),
      );
      expect(await db.dependentsDao.getActiveCount(), 1);
    });

    test('upgrades v4 database to v12 adding v6/v7 cnpj_preferences columns',
        () async {
      final unixDate = DateTime(2024, 9, 10).millisecondsSinceEpoch ~/ 1000;

      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb
              ..execute('''
                CREATE TABLE expenses (
                  id TEXT NOT NULL PRIMARY KEY,
                  date INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  amount_in_cents INTEGER NOT NULL,
                  description TEXT NOT NULL,
                  receipt_path TEXT,
                  beneficiario TEXT,
                  cnpj TEXT,
                  origem TEXT NOT NULL DEFAULT 'MANUAL',
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER,
                  deleted_at INTEGER
                )
              ''')
              ..execute('''
                CREATE TABLE receipts (
                  id TEXT NOT NULL PRIMARY KEY,
                  expense_id TEXT NOT NULL REFERENCES expenses (id),
                  local_path TEXT NOT NULL,
                  mime_type TEXT,
                  tamanho_bytes INTEGER,
                  ocr_status TEXT,
                  created_at INTEGER NOT NULL
                )
              ''')
              ..execute('''
                CREATE TABLE cnpj_preferences (
                  cnpj TEXT NOT NULL PRIMARY KEY,
                  category TEXT NOT NULL,
                  updated_at INTEGER NOT NULL
                )
              ''')
              ..execute(
                '''
                INSERT INTO cnpj_preferences (cnpj, category, updated_at)
                VALUES ('12345678000190', 'saude', $unixDate)
                ''',
              )
              ..execute('PRAGMA user_version = 4');
          },
        ),
      );
      addTearDown(db.close);

      final existing = await db.cnpjPreferenceDao.getByKey('12345678000190');
      expect(existing, isNotNull);
      expect(existing!.category, 'saude');
      expect(existing.beneficiario, isNull);
      expect(existing.cnaeDescricao, isNull);

      final versionRow =
          await db.customSelect('PRAGMA user_version').getSingle();
      expect(versionRow.read<int>('user_version'), 14);

      await db.cnpjPreferenceDao.upsert(
        '12345678000190',
        'saude',
        beneficiario: 'Hospital Central',
        cnaeDescricao: 'Atendimento hospitalar',
      );
      final updated = await db.cnpjPreferenceDao.getByKey('12345678000190');
      expect(updated!.beneficiario, 'Hospital Central');
      expect(updated.cnaeDescricao, 'Atendimento hospitalar');
    });

    test(
      'upgrades v11 database to v12 preserving rows with null dependentId '
      'and supporting linked expenses',
      () async {
        final unixDate = DateTime(2025, 3, 15).millisecondsSinceEpoch ~/ 1000;
        final unixBirth = DateTime(2016, 7, 10).millisecondsSinceEpoch ~/ 1000;

        final db = AppDatabase.forTesting(
          NativeDatabase.memory(
            setup: (rawDb) {
              rawDb
                ..execute('''
                  CREATE TABLE expenses (
                    id TEXT NOT NULL PRIMARY KEY,
                    date INTEGER NOT NULL,
                    category TEXT NOT NULL,
                    amount_in_cents INTEGER NOT NULL,
                    description TEXT NOT NULL,
                    receipt_path TEXT,
                    beneficiario TEXT,
                    cnpj TEXT,
                    origem TEXT NOT NULL DEFAULT 'MANUAL',
                    created_at INTEGER NOT NULL,
                    updated_at INTEGER,
                    deleted_at INTEGER
                  )
                ''')
                ..execute('''
                  CREATE TABLE receipts (
                    id TEXT NOT NULL PRIMARY KEY,
                    expense_id TEXT NOT NULL REFERENCES expenses (id),
                    local_path TEXT NOT NULL,
                    mime_type TEXT,
                    tamanho_bytes INTEGER,
                    ocr_status TEXT,
                    created_at INTEGER NOT NULL
                  )
                ''')
                ..execute('''
                  CREATE TABLE cnpj_preferences (
                    cnpj TEXT NOT NULL PRIMARY KEY,
                    category TEXT NOT NULL,
                    beneficiario TEXT,
                    cnae_descricao TEXT,
                    updated_at INTEGER NOT NULL
                  )
                ''')
                ..execute('''
                  CREATE TABLE app_settings (
                    key TEXT NOT NULL PRIMARY KEY,
                    value TEXT NOT NULL
                  )
                ''')
                ..execute('''
                  CREATE TABLE recurring_expenses (
                    id TEXT NOT NULL PRIMARY KEY,
                    description TEXT NOT NULL,
                    amount_in_cents INTEGER NOT NULL,
                    category TEXT NOT NULL,
                    frequency TEXT NOT NULL,
                    day_of_month INTEGER,
                    reference_date INTEGER NOT NULL,
                    next_due_date INTEGER NOT NULL,
                    beneficiario TEXT,
                    cnpj TEXT,
                    is_active INTEGER NOT NULL DEFAULT 1,
                    created_at INTEGER NOT NULL,
                    updated_at INTEGER,
                    deleted_at INTEGER
                  )
                ''')
                ..execute('''
                  CREATE TABLE filter_favorites (
                    id TEXT NOT NULL PRIMARY KEY,
                    nome TEXT NOT NULL,
                    categorias TEXT,
                    data_inicio INTEGER,
                    data_fim INTEGER,
                    valor_min INTEGER,
                    valor_max INTEGER,
                    com_comprovante INTEGER,
                    criado_em INTEGER NOT NULL,
                    atualizado_em INTEGER NOT NULL
                  )
                ''')
                ..execute('''
                  CREATE TABLE dependents (
                    id TEXT NOT NULL PRIMARY KEY,
                    name TEXT NOT NULL,
                    relationship TEXT NOT NULL,
                    birth_date INTEGER NOT NULL,
                    created_at INTEGER NOT NULL,
                    updated_at INTEGER,
                    deleted_at INTEGER
                  )
                ''')
                ..execute(
                  '''
                  INSERT INTO dependents (id, name, relationship, birth_date, created_at)
                  VALUES ('dep-v11', 'Lucas', 'filho', $unixBirth, $unixDate)
                  ''',
                )
                ..execute(
                  '''
                  INSERT INTO expenses
                    (id, date, category, amount_in_cents, description, created_at)
                  VALUES
                    ('exp-pre-v12', $unixDate, 'educacao', 150000, 'Faculdade', $unixDate)
                  ''',
                )
                ..execute(
                  '''
                  INSERT INTO recurring_expenses
                    (id, description, amount_in_cents, category, frequency, reference_date, next_due_date, created_at)
                  VALUES
                    ('rec-pre-v12', 'Escola', 80000, 'educacao', 'mensal', $unixDate, $unixDate, $unixDate)
                  ''',
                )
                ..execute('PRAGMA user_version = 11');
            },
          ),
        );
        addTearDown(db.close);

        // Trigger migration and verify version == 14.
        final existingExpenses = await db.expenseDao.getAll();
        final versionRow =
            await db.customSelect('PRAGMA user_version').getSingle();
        expect(versionRow.read<int>('user_version'), 14);

        // Pre-existing expense and recurring template default to
        // dependentId == null (Titular).
        expect(existingExpenses, hasLength(1));
        expect(existingExpenses.single.id, 'exp-pre-v12');
        expect(existingExpenses.single.dependentId, isNull);

        final existingRecurring =
            await db.recurringExpenseDao.getById('rec-pre-v12');
        expect(existingRecurring, isNotNull);
        expect(existingRecurring!.dependentId, isNull);

        // Verify idx_expenses_dependent_id index was created.
        final indexRows = await db.customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index'",
        ).get();
        final indexNames =
            indexRows.map((r) => r.read<String>('name')).toSet();
        expect(indexNames, contains('idx_expenses_dependent_id'));

        // Verify inserting linked expense and recurring template works.
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-linked',
            date: DateTime(2025, 4, 10),
            category: 'educacao',
            amountInCents: 90000,
            description: 'Mensalidade escolar',
            dependentId: const Value('dep-v11'),
            createdAt: DateTime(2025, 4, 10),
          ),
        );
        await db.recurringExpenseDao.insertRecurringExpense(
          RecurringExpensesCompanion.insert(
            id: 'rec-linked',
            description: 'Plano de Saúde Lucas',
            amountInCents: 45000,
            category: 'saude',
            frequency: 'mensal',
            referenceDate: DateTime(2025, 4),
            nextDueDate: DateTime(2025, 5),
            dependentId: const Value('dep-v11'),
            createdAt: DateTime(2025, 4),
          ),
        );

        final linkedExp = await db.expenseDao.watchById('exp-linked').first;
        expect(linkedExp?.dependentId, 'dep-v11');
        expect(await db.expenseDao.countByDependentId('dep-v11'), 1);

        final linkedRec = await db.recurringExpenseDao.getById('rec-linked');
        expect(linkedRec?.dependentId, 'dep-v11');
      },
    );

    test(
      'upgrades v12 database to v13 creating monthly_checkins table',
      () async {
        final unixDate = DateTime(2026, 10, 15).millisecondsSinceEpoch ~/ 1000;

        final db = AppDatabase.forTesting(
          NativeDatabase.memory(
            setup: (rawDb) {
              rawDb
                ..execute('''
                  CREATE TABLE expenses (
                    id TEXT NOT NULL PRIMARY KEY,
                    date INTEGER NOT NULL,
                    category TEXT NOT NULL,
                    amount_in_cents INTEGER NOT NULL,
                    description TEXT NOT NULL,
                    receipt_path TEXT,
                    beneficiario TEXT,
                    cnpj TEXT,
                    origem TEXT NOT NULL DEFAULT 'MANUAL',
                    dependent_id TEXT,
                    created_at INTEGER NOT NULL,
                    updated_at INTEGER,
                    deleted_at INTEGER
                  )
                ''')
                ..execute('''
                  INSERT INTO expenses
                    (id, date, category, amount_in_cents, description, created_at)
                  VALUES
                    ('exp-v12', $unixDate, 'saude', 25000, 'Consulta v12', $unixDate)
                ''')
                ..execute('PRAGMA user_version = 12');
            },
          ),
        );
        addTearDown(db.close);

        final existing = await db.expenseDao.getAll();
        expect(existing, hasLength(1));

        final versionRow =
            await db.customSelect('PRAGMA user_version').getSingle();
        expect(versionRow.read<int>('user_version'), 14);

        await db.monthlyCheckinDao.upsertCheckin(
          year: 2026,
          month: 10,
          outcome: 'completed',
          now: DateTime(2026, 11, 2, 9),
        );
        final saved = await db.monthlyCheckinDao.getByMonth(2026, 10);
        expect(saved, isNotNull);
        expect(saved!.outcome, 'completed');
      },
    );

    test(
      'upgrades v13 database to v14 preserving rows and adding sync schema',
      () async {
        final unixDate =
            DateTime(2026, 11, 10).millisecondsSinceEpoch ~/ 1000;

        final db = AppDatabase.forTesting(
          NativeDatabase.memory(
            setup: (rawDb) {
              rawDb
                ..execute('''
                  CREATE TABLE expenses (
                    id TEXT NOT NULL PRIMARY KEY,
                    date INTEGER NOT NULL,
                    category TEXT NOT NULL,
                    amount_in_cents INTEGER NOT NULL,
                    description TEXT NOT NULL,
                    receipt_path TEXT,
                    beneficiario TEXT,
                    cnpj TEXT,
                    dependent_id TEXT,
                    origem TEXT NOT NULL DEFAULT 'MANUAL',
                    created_at INTEGER NOT NULL,
                    updated_at INTEGER,
                    deleted_at INTEGER
                  )
                ''')
                ..execute('''
                  CREATE TABLE receipts (
                    id TEXT NOT NULL PRIMARY KEY,
                    expense_id TEXT NOT NULL REFERENCES expenses (id),
                    local_path TEXT NOT NULL,
                    mime_type TEXT,
                    tamanho_bytes INTEGER,
                    ocr_status TEXT,
                    created_at INTEGER NOT NULL
                  )
                ''')
                ..execute('''
                  CREATE TABLE monthly_checkins (
                    year INTEGER NOT NULL,
                    month INTEGER NOT NULL,
                    outcome TEXT NOT NULL,
                    completed_at INTEGER NOT NULL,
                    updated_at INTEGER NOT NULL,
                    PRIMARY KEY (year, month)
                  )
                ''')
                ..execute('''
                  INSERT INTO expenses (
                    id, date, category, amount_in_cents, description, created_at
                  ) VALUES (
                    'exp-v13', $unixDate, 'saude', 42000,
                    'Consulta v13', $unixDate
                  )
                ''')
                ..execute('''
                  INSERT INTO receipts (
                    id, expense_id, local_path, mime_type,
                    tamanho_bytes, ocr_status, created_at
                  ) VALUES (
                    'rec-v13', 'exp-v13', 'receipt_rec-v13.jpg', 'image/jpeg',
                    2048, 'success', $unixDate
                  )
                ''')
                ..execute('''
                  INSERT INTO monthly_checkins
                    (year, month, outcome, completed_at, updated_at)
                  VALUES
                    (2026, 11, 'completed', $unixDate, $unixDate)
                ''')
                ..execute('PRAGMA user_version = 13');
            },
          ),
        );
        addTearDown(db.close);

        // Trigger migration and verify version == 14.
        final expenses = await db.expenseDao.getAll();
        final versionRow =
            await db.customSelect('PRAGMA user_version').getSingle();
        expect(versionRow.read<int>('user_version'), 14);

        // Pre-existing v13 rows remain intact with v14 receipt defaults.
        expect(expenses.single.id, 'exp-v13');
        final receipt = await db.receiptDao.findById('rec-v13');
        expect(receipt, isNotNull);
        expect(receipt!.sha256, isNull);
        expect(receipt.remoteStoragePath, isNull);
        expect(receipt.syncState, 'local_only');
        final checkin = await db.monthlyCheckinDao.getByMonth(2026, 11);
        expect(checkin?.outcome, 'completed');

        // Verify v14 indexes exist.
        final indexRows = await db.customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index'",
        ).get();
        final indexNames =
            indexRows.map((r) => r.read<String>('name')).toSet();
        expect(
          indexNames,
          containsAll([
            'idx_sync_outbox_entity',
            'idx_sync_outbox_status_retry',
          ]),
        );

        // Verify new receipt columns and v14 DAOs support full CRUD.
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-v14',
            expenseId: 'exp-v13',
            localPath: 'receipt_rec-v14.jpg',
            sha256: const Value('deadbeef'),
            remoteStoragePath: const Value('users/u1/receipts/rec-v14.jpg'),
            syncState: const Value('synced'),
            createdAt: DateTime(2026, 11, 12),
          ),
        );
        final v14Receipt = await db.receiptDao.findById('rec-v14');
        expect(v14Receipt?.sha256, 'deadbeef');
        expect(
          v14Receipt?.remoteStoragePath,
          'users/u1/receipts/rec-v14.jpg',
        );
        expect(v14Receipt?.syncState, 'synced');

        await db.accountantLinkDao.upsertState(
          AccountantLinkStateCompanion.insert(
            clientUid: const Value('uid-13'),
            activeAccountantId: const Value('acc-13'),
            accountantName: const Value('Silva Contabilidade'),
            status: const Value(AccountantLinkStatusValues.linked),
          ),
        );
        expect(await db.accountantLinkDao.isLinked(), isTrue);

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-v13',
          operation: 'upsert',
          payloadJson: '{}',
        );
        expect(await db.syncOutboxDao.getAll(), hasLength(1));

        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-v13',
          accountantId: 'acc-13',
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          reviewedAt: DateTime(2026, 11, 13),
        );
        final review = await db.expenseReviewDao.getByExpenseId('exp-v13');
        expect(review?.note, 'Falta CNPJ');
      },
    );

    test('upgrades v13 database with pre-existing v14 columns idempotently',
        () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb
              ..execute('''
                CREATE TABLE expenses (
                  id TEXT NOT NULL PRIMARY KEY,
                  date INTEGER NOT NULL,
                  category TEXT NOT NULL,
                  amount_in_cents INTEGER NOT NULL,
                  description TEXT NOT NULL,
                  receipt_path TEXT,
                  beneficiario TEXT,
                  cnpj TEXT,
                  dependent_id TEXT,
                  origem TEXT NOT NULL DEFAULT 'MANUAL',
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER,
                  deleted_at INTEGER
                )
              ''')
              ..execute('''
                CREATE TABLE receipts (
                  id TEXT NOT NULL PRIMARY KEY,
                  expense_id TEXT NOT NULL REFERENCES expenses (id),
                  local_path TEXT NOT NULL,
                  mime_type TEXT,
                  tamanho_bytes INTEGER,
                  ocr_status TEXT,
                  sha256 TEXT,
                  remote_storage_path TEXT,
                  sync_state TEXT NOT NULL DEFAULT 'local_only',
                  created_at INTEGER NOT NULL
                )
              ''')
              ..execute('''
                CREATE TABLE sync_outbox (
                  id TEXT NOT NULL PRIMARY KEY,
                  entity_type TEXT NOT NULL,
                  entity_id TEXT NOT NULL,
                  operation TEXT NOT NULL,
                  payload_json TEXT NOT NULL,
                  attempt_count INTEGER NOT NULL DEFAULT 0,
                  next_retry_at INTEGER,
                  last_error TEXT,
                  status TEXT NOT NULL DEFAULT 'pending',
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER NOT NULL
                )
              ''')
              ..execute(
                'CREATE INDEX idx_sync_outbox_entity '
                'ON sync_outbox(entity_type, entity_id)',
              )
              ..execute('PRAGMA user_version = 13');
          },
        ),
      );
      addTearDown(db.close);

      expect(await db.expenseDao.getAll(), isEmpty);
      final versionRow =
          await db.customSelect('PRAGMA user_version').getSingle();
      expect(versionRow.read<int>('user_version'), 14);
      expect(await db.accountantLinkDao.getState(), isNull);
      expect(await db.expenseReviewDao.getByExpenseId('missing'), isNull);
    });
  });
}
