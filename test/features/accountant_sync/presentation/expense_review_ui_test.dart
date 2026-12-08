import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/expense_adjustment_banner.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/expense_review_badge.dart';
import 'package:deduzai/features/expense_entry/presentation/providers/expense_form_provider.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/expense_form_screen.dart';
import 'package:deduzai/features/expense_list/presentation/widgets/expense_list_tile.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
  });

  Future<void> setLinkedState() => db.accountantLinkDao.upsertState(
    const AccountantLinkStateCompanion(
      id: Value(1),
      clientUid: Value('client-1'),
      activeAccountantId: Value('acc-1'),
      accountantName: Value('Dra. Ana Silva'),
      status: Value(AccountantLinkStatusValues.linked),
    ),
  );

  Future<Expense> insertExpense({
    required String id,
    DeductionCategory category = DeductionCategory.educacao,
    String description = 'Mensalidade',
    int amountInCents = 15000,
  }) async {
    final now = DateTime(2026, 5, 10);
    await db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: id,
        date: now,
        category: category.name,
        amountInCents: amountInCents,
        description: description,
        createdAt: now,
      ),
    );
    return (await db.expenseDao.getAll()).firstWhere((e) => e.id == id);
  }

  Future<void> insertReview({
    required String expenseId,
    required String status,
    String? note,
    DeductionCategory? suggestedCategory,
    bool localResubmitted = false,
  }) => db.expenseReviewDao.upsertReview(
    expenseId: expenseId,
    accountantId: 'acc-1',
    status: status,
    reviewedAt: DateTime(2026, 5, 11),
    note: note,
    suggestedCategory: suggestedCategory?.name,
    localResubmitted: localResubmitted,
  );

  Widget buildTileHost(Expense expense) => ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ExpenseListTile(expense: expense, onTap: () {}),
      ),
    ),
  );

  Future<GoRouter> openEditForm(WidgetTester tester, String expenseId) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/edit/$expenseId',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(),
          routes: [
            GoRoute(
              path: 'edit/:id',
              builder: (_, state) =>
                  ExpenseFormScreen(expenseId: state.pathParameters['id']),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    await tester.runAsync(
      () => container.read(expenseFormProvider(expenseId).future),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('ExpenseListTile review badge', () {
    testWidgets('renders zero review badges when unlinked', (tester) async {
      final expense = await insertExpense(id: 'exp-unlinked');
      await insertReview(
        expenseId: expense.id,
        status: ExpenseReviewStatusValues.needsFix,
        note: 'Falta CNPJ',
      );

      await tester.pumpWidget(buildTileHost(expense));
      await tester.pumpAndSettle();

      for (final label in const [
        'Aguardando revisão',
        'Aprovado',
        'Precisa de ajuste',
        'Reenviado para revisão',
      ]) {
        expect(find.text(label), findsNothing);
      }
      expect(tester.getSize(find.byType(ExpenseReviewBadge)), Size.zero);
    });

    testWidgets(
      'renders all 4 review badge labels accurately when linked',
      (tester) async {
        await setLinkedState();

        final noReview = await insertExpense(id: 'exp-none');
        final pending = await insertExpense(id: 'exp-pending');
        final approved = await insertExpense(id: 'exp-approved');
        final needsFix = await insertExpense(id: 'exp-needs-fix');
        final resubmitted = await insertExpense(id: 'exp-resubmitted');

        await insertReview(
          expenseId: pending.id,
          status: ExpenseReviewStatusValues.pending,
        );
        await insertReview(
          expenseId: approved.id,
          status: ExpenseReviewStatusValues.approved,
        );
        await insertReview(
          expenseId: needsFix.id,
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
        );
        await insertReview(
          expenseId: resubmitted.id,
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          localResubmitted: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      ExpenseListTile(expense: noReview, onTap: () {}),
                      ExpenseListTile(expense: pending, onTap: () {}),
                      ExpenseListTile(expense: approved, onTap: () {}),
                      ExpenseListTile(expense: needsFix, onTap: () {}),
                      ExpenseListTile(expense: resubmitted, onTap: () {}),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aguardando revisão'), findsNWidgets(2));
        expect(find.text('Aprovado'), findsOneWidget);
        expect(find.text('Precisa de ajuste'), findsOneWidget);
        expect(find.text('Reenviado para revisão'), findsOneWidget);
      },
    );

    testWidgets('clears review badge reactively when unlinked', (tester) async {
      await setLinkedState();
      final expense = await insertExpense(id: 'exp-unlink-clear');
      await insertReview(
        expenseId: expense.id,
        status: ExpenseReviewStatusValues.approved,
      );

      await tester.pumpWidget(buildTileHost(expense));
      await tester.pumpAndSettle();
      expect(find.text('Aprovado'), findsOneWidget);

      await db.accountantLinkDao.clear();
      await tester.pumpAndSettle();

      expect(find.text('Aprovado'), findsNothing);
      expect(find.text('Aguardando revisão'), findsNothing);
      expect(tester.getSize(find.byType(ExpenseReviewBadge)), Size.zero);
    });
  });

  group('ExpenseFormScreen adjustment banner', () {
    testWidgets('renders zero adjustment banners when unlinked', (
      tester,
    ) async {
      final expense = await insertExpense(id: 'exp-form-unlinked');
      await insertReview(
        expenseId: expense.id,
        status: ExpenseReviewStatusValues.needsFix,
        note: 'Falta CNPJ',
        suggestedCategory: DeductionCategory.saude,
      );

      await openEditForm(tester, expense.id);

      expect(find.text('Precisa de ajuste'), findsNothing);
      expect(find.text('Falta CNPJ'), findsNothing);
      expect(find.text('Aplicar categoria: Saúde'), findsNothing);
      expect(find.text('Reenviado para revisão'), findsNothing);
      expect(
        tester.getSize(find.byType(ExpenseAdjustmentBanner)).height,
        0,
      );
    });

    testWidgets(
      'displays note and applies suggested category on tap before saving',
      (tester) async {
        await setLinkedState();
        final expense = await insertExpense(
          id: 'exp-form-fix',
          description: 'Consulta médica',
        );
        await insertReview(
          expenseId: expense.id,
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          suggestedCategory: DeductionCategory.saude,
        );

        await openEditForm(tester, expense.id);

        expect(find.text('Precisa de ajuste'), findsOneWidget);
        expect(find.text('Falta CNPJ'), findsOneWidget);
        expect(find.text('Aplicar categoria: Saúde'), findsOneWidget);

        ChoiceChip chipFor(String label) => tester.widget<ChoiceChip>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(ChoiceChip),
          ),
        );

        expect(chipFor('Educação').selected, isTrue);
        expect(chipFor('Saúde').selected, isFalse);

        await tester.tap(find.text('Aplicar categoria: Saúde'));
        await tester.pumpAndSettle();

        expect(chipFor('Saúde').selected, isTrue);
        expect(chipFor('Educação').selected, isFalse);

        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        final updated = await db.expenseDao.getAll();
        expect(
          updated.firstWhere((e) => e.id == expense.id).category,
          DeductionCategory.saude.name,
        );

        final review = await db.expenseReviewDao.getByExpenseId(expense.id);
        expect(review?.localResubmitted, isTrue);
      },
    );

    testWidgets('displays resubmitted banner when localResubmitted is true', (
      tester,
    ) async {
      await setLinkedState();
      final expense = await insertExpense(id: 'exp-form-resubmitted');
      await insertReview(
        expenseId: expense.id,
        status: ExpenseReviewStatusValues.needsFix,
        note: 'Falta CNPJ',
        suggestedCategory: DeductionCategory.saude,
        localResubmitted: true,
      );

      await openEditForm(tester, expense.id);

      expect(find.text('Reenviado para revisão'), findsOneWidget);
      expect(find.text('Precisa de ajuste'), findsNothing);
      expect(find.text('Aplicar categoria: Saúde'), findsNothing);
    });

    testWidgets('omits adjustment banner when review is approved', (
      tester,
    ) async {
      await setLinkedState();
      final expense = await insertExpense(id: 'exp-form-approved');
      await insertReview(
        expenseId: expense.id,
        status: ExpenseReviewStatusValues.approved,
      );

      await openEditForm(tester, expense.id);

      expect(find.text('Precisa de ajuste'), findsNothing);
      expect(find.text('Reenviado para revisão'), findsNothing);
      expect(
        tester.getSize(find.byType(ExpenseAdjustmentBanner)).height,
        0,
      );
    });
  });
}
