import 'dart:convert';
import 'dart:io';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/app_shell.dart';
import 'package:deduzai/app/bootstrap.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/accountant_sync/data/lazy_firebase_initializer.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/expense_review_badge.dart';
import 'package:deduzai/features/annual_summary/data/export_options.dart';
import 'package:deduzai/features/annual_summary/data/export_service.dart';
import 'package:deduzai/features/annual_summary/domain/annual_summary_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:deduzai/features/expense_list/presentation/screens/expense_list_screen.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../features/annual_summary/data/pdf_test_text.dart';

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

class _NoNetworkHttpOverrides extends HttpOverrides {
  int httpAttempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    httpAttempts++;
    throw StateError(
      'Unexpected network call in offline organic regression test',
    );
  }
}

void main() {
  late AppDatabase db;
  late _MockNotificationService notificationService;
  late _MockNotificationScheduler notificationScheduler;
  late _NoNetworkHttpOverrides httpOverrides;
  HttpOverrides? previousHttpOverrides;
  late Directory tempDir;

  setUpAll(() => initializeDateFormatting('pt_BR'));

  setUp(() {
    LazyFirebaseInitializer.resetForTesting();
    FiscalYearTaxConfig.clearCloudOverrides();
    previousHttpOverrides = HttpOverrides.current;
    httpOverrides = _NoNetworkHttpOverrides();
    HttpOverrides.global = httpOverrides;

    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    notificationService = _MockNotificationService();
    notificationScheduler = _MockNotificationScheduler();
    when(
      () => notificationService.checkPermission(),
    ).thenAnswer((_) async => true);
    when(
      () => notificationService.requestPermission(),
    ).thenAnswer((_) async => true);
    when(() => notificationScheduler.scheduleAll()).thenAnswer((_) async {});
    tempDir = Directory.systemTemp.createTempSync(
      'deduzai_offline_organic_test_',
    );
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            channel,
            (call) async =>
                call.method == 'getTemporaryDirectory' ? tempDir.path : null,
          );
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });
  });

  tearDown(() async {
    HttpOverrides.global = previousHttpOverrides;
    FiscalYearTaxConfig.clearCloudOverrides();
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('strict HttpOverrides guard records and blocks any network call', () {
    expect(identical(HttpOverrides.current, httpOverrides), isTrue);
    expect(httpOverrides.httpAttempts, 0);
    expect(
      HttpClient.new,
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Unexpected network call in offline organic regression test',
        ),
      ),
    );
    expect(httpOverrides.httpAttempts, 1);
  });

  testWidgets(
    'organic unlinked user completes launch, onboarding, expense with '
    'receipt, and CSV/PDF exports with zero Firebase or network activity',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Cold Launch (preloadStartupState -> DeduzAiApp)
      final preloadContainer = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      final startup = await preloadStartupState(
        preloadContainer,
      ).whenComplete(preloadContainer.dispose);

      expect(startup.onboardingCompleted, isFalse);
      expect(startup.appLockConfig.enabled, isFalse);

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(notificationService),
          notificationSchedulerProvider.overrideWithValue(
            notificationScheduler,
          ),
          receiptFileExistsCheckerProvider.overrideWithValue(
            (path) async => File(path).existsSync(),
          ),
          initialAppLockConfigProvider.overrideWithValue(startup.appLockConfig),
          initialOnboardingCompletedProvider.overrideWithValue(
            startup.onboardingCompleted,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DeduzAiApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(find.byType(ExpenseListScreen), findsNothing);
      expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);
      expect(
        container.read(lazyFirebaseInitializerProvider).isInitialized,
        isFalse,
      );
      expect(httpOverrides.httpAttempts, 0);

      // 2. Organic Onboarding (4-step flow without linking)
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      expect(find.text('Frequência'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Adicionar dependente'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Tudo pronto!'), findsOneWidget);

      await tester.tap(find.text('Explorar o app'));
      await tester.pumpAndSettle();

      expect(
        await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
        'true',
      );
      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(ExpenseListScreen), findsOneWidget);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Nenhum gasto registrado'), findsOneWidget);

      // 3. Log Expense + Receipt
      final now = DateTime.now();
      final currentYear = now.year;
      final expenseDate = DateTime(currentYear, now.month);
      final receiptFile = File('${tempDir.path}/receipt_consulta.jpg');

      await tester.runAsync(() async {
        final imageBytes = img.encodeJpg(img.Image(width: 24, height: 24));
        await receiptFile.writeAsBytes(imageBytes);

        await container.read(expenseServiceProvider).createExpense(
              date: expenseDate,
              category: DeductionCategory.saude,
              amountInCents: 35000,
              description: 'Consulta cardiologia',
              beneficiario: 'Clínica Coração',
              cnpj: '12345678000190',
              imagePath: receiptFile.path,
              ocrStatus: OcrStatus.success,
            );
      });

      await tester.pumpAndSettle();
      // Allow async receipt file-existence check in MonthlyCheckinHomeCard to
      // settle cleanly before asserting UI state.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Consulta cardiologia'), findsOneWidget);
      expect(find.text('Clínica Coração'), findsOneWidget);
      expect(find.text('Recibo OK'), findsOneWidget);
      expect(find.text('1 de 1 · 100%'), findsOneWidget);

      for (final reviewLabel in const [
        'Aguardando revisão',
        'Aprovado',
        'Precisa de ajuste',
        'Reenviado para revisão',
      ]) {
        expect(find.text(reviewLabel), findsNothing);
      }
      expect(find.byType(ExpenseReviewBadge), findsOneWidget);
      expect(tester.getSize(find.byType(ExpenseReviewBadge)), Size.zero);

      // 4. Export Reports (CSV & PDF)
      late List<Expense> expenses;
      late Map<String, List<Receipt>> storedReceipts;
      late File csvFile;
      late File pdfFile;

      await tester.runAsync(() async {
        expenses = await db.expenseDao.watchByYear(currentYear).first;
        expect(expenses, hasLength(1));
        storedReceipts = await db.receiptDao.getReceiptsByExpenseIds([
          expenses.single.id,
        ]);
        expect(storedReceipts[expenses.single.id], hasLength(1));

        final summary = await container
            .read(annualSummaryServiceProvider)
            .computeAsync(expenses, currentYear);
        expect(summary.fiscalYear, currentYear);
        expect(summary.totalInCents, 35000);
        expect(summary.totalDeductibleInCents, 35000);
        expect(summary.categories, hasLength(1));

        final exportService = container.read(exportServiceProvider);
        csvFile = await exportService.generateCsv(expenses, currentYear);
        pdfFile = await exportService.generatePdf(
          summary,
          expenses,
          options: const ExportOptions(includeReceiptAppendix: true),
        );
      });

      expect(csvFile.existsSync(), isTrue);
      expect(csvFile.lengthSync(), greaterThan(0));
      final csvBytes = csvFile.readAsBytesSync();
      expect(csvBytes.take(3), [0xEF, 0xBB, 0xBF]);
      final csvLines = LineSplitter.split(
        utf8.decode(csvBytes.sublist(3)),
      ).toList();
      expect(csvLines, hasLength(2));
      expect(csvLines[1], contains('Consulta cardiologia'));
      expect(csvLines[1], contains('Clínica Coração'));
      expect(csvLines[1], contains('350.00'));
      expect(csvLines[1], endsWith(',sim'));

      expect(pdfFile.existsSync(), isTrue);
      expect(pdfFile.lengthSync(), greaterThan(0));
      final pdfBytes = pdfFile.readAsBytesSync();
      expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');
      final pdfText = readPdfText(pdfBytes).join(' ');
      expect(pdfText, contains('Clínica Coração'));
      expect(pdfText, contains('12.345.678/0001-90'));
      expect(pdfText, contains('Anexo de Comprovantes'));

      // 5. Strict Offline & Isolation Assertions
      expect(httpOverrides.httpAttempts, 0);
      expect(LazyFirebaseInitializer.hasEverInitialized, isFalse);
      expect(
        container.read(lazyFirebaseInitializerProvider).isInitialized,
        isFalse,
      );
      await tester.runAsync(() async {
        expect(await db.syncOutboxDao.getAll(), isEmpty);
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(await db.accountantLinkDao.isLinked(), isFalse);
        expect(await db.expenseReviewDao.watchAllMap().first, isEmpty);
      });

      // Unmount app cleanly before Riverpod container disposal and DB close.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
