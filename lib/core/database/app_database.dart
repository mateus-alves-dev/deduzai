import 'dart:io';

import 'package:deduzai/core/database/daos/accountant_link_dao.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/cnpj_preference_dao.dart';
import 'package:deduzai/core/database/daos/dependents_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/daos/expense_review_dao.dart';
import 'package:deduzai/core/database/daos/filter_favorite_dao.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:deduzai/core/database/daos/receipt_dao.dart';
import 'package:deduzai/core/database/daos/recurring_expense_dao.dart';
import 'package:deduzai/core/database/daos/sync_outbox_dao.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/database/tables/cnpj_preferences_table.dart';
import 'package:deduzai/core/database/tables/dependents_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/database/tables/expenses_table.dart';
import 'package:deduzai/core/database/tables/filter_favorites_table.dart';
import 'package:deduzai/core/database/tables/monthly_checkins_table.dart';
import 'package:deduzai/core/database/tables/receipts_table.dart';
import 'package:deduzai/core/database/tables/recurring_expenses_table.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Expenses,
    Receipts,
    CnpjPreferences,
    AppSettings,
    RecurringExpenses,
    FilterFavorites,
    Dependents,
    MonthlyCheckins,
    AccountantLinkState,
    SyncOutbox,
    ExpenseReviews,
  ],
  daos: [
    ExpenseDao,
    ReceiptDao,
    CnpjPreferenceDao,
    AppSettingsDao,
    RecurringExpenseDao,
    FilterFavoriteDao,
    DependentsDao,
    MonthlyCheckinDao,
    AccountantLinkDao,
    SyncOutboxDao,
    ExpenseReviewDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 14;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createV14Indexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(expenses, expenses.beneficiario);
        await m.addColumn(expenses, expenses.origem);
      }
      if (from < 3) {
        await m.addColumn(expenses, expenses.cnpj);
        await m.addColumn(receipts, receipts.mimeType);
        await m.addColumn(receipts, receipts.tamanhoBytes);
        await m.addColumn(receipts, receipts.ocrStatus);
      }
      if (from < 4) {
        await m.createTable(cnpjPreferences);
      }
      if (from < 5) {
        await m.createTable(appSettings);
      }
      if (from >= 4 && from < 6) {
        await m.addColumn(cnpjPreferences, cnpjPreferences.beneficiario);
      }
      if (from >= 4 && from < 7) {
        await m.addColumn(cnpjPreferences, cnpjPreferences.cnaeDescricao);
      }
      if (from < 8) {
        await m.createTable(recurringExpenses);
      }
      if (from < 9) {
        await m.createTable(filterFavorites);
      }
      if (from < 10) {
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_expenses_deleted_at '
          'ON expenses(deleted_at)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_expenses_category '
          'ON expenses(category)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_receipts_expense_id '
          'ON receipts(expense_id)',
        );
      }
      if (from < 11) {
        await m.createTable(dependents);
      }
      if (from < 12) {
        if (!await _hasColumn('expenses', 'dependent_id')) {
          await m.addColumn(expenses, expenses.dependentId);
        }
        if (from >= 8 &&
            !await _hasColumn('recurring_expenses', 'dependent_id')) {
          await m.addColumn(recurringExpenses, recurringExpenses.dependentId);
        }
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_expenses_dependent_id '
          'ON expenses(dependent_id)',
        );
      }
      if (from < 13) {
        if (!await _hasTable('monthly_checkins')) {
          await m.createTable(monthlyCheckins);
        }
      }
      if (from < 14) {
        if (await _hasTable('receipts')) {
          if (!await _hasColumn('receipts', 'sha256')) {
            await m.addColumn(receipts, receipts.sha256);
          }
          if (!await _hasColumn('receipts', 'remote_storage_path')) {
            await m.addColumn(receipts, receipts.remoteStoragePath);
          }
          if (!await _hasColumn('receipts', 'sync_state')) {
            await m.addColumn(receipts, receipts.syncState);
          }
        }
        if (!await _hasTable('accountant_link_state')) {
          await m.createTable(accountantLinkState);
        }
        if (!await _hasTable('sync_outbox')) {
          await m.createTable(syncOutbox);
        }
        if (!await _hasTable('expense_reviews')) {
          await m.createTable(expenseReviews);
        }
        await _createV14Indexes();
      }
    },
  );

  Future<void> _createV14Indexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sync_outbox_entity '
      'ON sync_outbox(entity_type, entity_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sync_outbox_status_retry '
      'ON sync_outbox(status, next_retry_at, created_at)',
    );
  }

  Future<bool> _hasTable(String table) async {
    final rows = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(table)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'deduzai.db'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
