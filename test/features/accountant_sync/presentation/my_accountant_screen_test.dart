import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/theme/app_theme.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:deduzai/features/accountant_sync/presentation/providers/accountant_sync_providers.dart';
import 'package:deduzai/features/accountant_sync/presentation/screens/my_accountant_screen.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/accountant_sign_in_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/invite_qr_scanner_sheet.dart';
import 'package:deduzai/features/accountant_sync/presentation/widgets/lgpd_consent_sheet.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountantAuthGateway extends Mock
    implements AccountantAuthGateway {}

class _MockAccountantFunctionsGateway extends Mock
    implements AccountantFunctionsGateway {}

class _MockSyncCloudGateway extends Mock implements SyncCloudGateway {}

class _MockReviewCloudGateway extends Mock implements ReviewCloudGateway {}

void main() {
  late AppDatabase db;
  late _MockAccountantAuthGateway authGateway;
  late _MockAccountantFunctionsGateway functionsGateway;
  late _MockSyncCloudGateway syncGateway;
  late _MockReviewCloudGateway reviewGateway;
  late StreamController<List<ExpenseReview>> reviewsStreamController;
  late AuthenticatedCloudUser? signedInUser;

  const testUser = AuthenticatedCloudUser(
    uid: 'client-uid-1',
    email: 'maria@example.com',
    displayName: 'Maria Silva',
  );

  final linkedAt = DateTime(2026, 4, 10, 14, 30);
  final consentAcceptedAt = DateTime(2026, 4, 10, 14, 29);

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(<String, int>{});
  });

  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    authGateway = _MockAccountantAuthGateway();
    functionsGateway = _MockAccountantFunctionsGateway();
    syncGateway = _MockSyncCloudGateway();
    reviewGateway = _MockReviewCloudGateway();
    reviewsStreamController =
        StreamController<List<ExpenseReview>>.broadcast();
    signedInUser = null;

    when(() => authGateway.currentUser).thenAnswer((_) => signedInUser);
    when(() => authGateway.signInWithGoogle()).thenAnswer((_) async {
      signedInUser = testUser;
      return testUser;
    });
    when(() => authGateway.signInWithApple()).thenAnswer((_) async {
      signedInUser = testUser;
      return testUser;
    });
    when(
      () => syncGateway.upsertExpense(
        clientUid: any(named: 'clientUid'),
        expenseId: any(named: 'expenseId'),
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => syncGateway.upsertDependent(
        clientUid: any(named: 'clientUid'),
        dependentId: any(named: 'dependentId'),
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => syncGateway.upsertMonthlyCheckin(
        clientUid: any(named: 'clientUid'),
        yearMonth: any(named: 'yearMonth'),
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => syncGateway.upsertTaxProfile(
        clientUid: any(named: 'clientUid'),
        grossIncomeByYear: any(named: 'grossIncomeByYear'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => reviewGateway.watchReviews(any()),
    ).thenAnswer((_) => reviewsStreamController.stream);
    when(
      () => reviewGateway.fetchReviews(any()),
    ).thenAnswer((_) async => const []);
  });

  tearDown(() async {
    await reviewsStreamController.close();
    await db.close();
  });

  Widget buildApp({Widget? home, TargetPlatform? themePlatform}) {
    final baseTheme = AppTheme.light;
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        accountantAuthGatewayProvider.overrideWithValue(authGateway),
        accountantFunctionsGatewayProvider.overrideWithValue(functionsGateway),
        syncCloudGatewayProvider.overrideWithValue(syncGateway),
        reviewCloudGatewayProvider.overrideWithValue(reviewGateway),
      ],
      child: MaterialApp(
        theme: themePlatform == null
            ? baseTheme
            : baseTheme.copyWith(platform: themePlatform),
        home: home ?? const MyAccountantScreen(),
      ),
    );
  }

  Future<void> seedLocalExpense({
    String id = 'exp-1',
    String description = 'Consulta médica',
    bool withReceipt = false,
  }) async {
    final now = DateTime(2026, 4, 5, 10);
    await db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            id: id,
            date: now,
            category: 'saude',
            amountInCents: 35000,
            description: description,
            createdAt: now,
          ),
        );
    if (withReceipt) {
      await db
          .into(db.receipts)
          .insert(
            ReceiptsCompanion.insert(
              id: 'rec-$id',
              expenseId: id,
              localPath: '/tmp/non_existent_for_unlink_test_$id.jpg',
              mimeType: const Value('image/jpeg'),
              tamanhoBytes: const Value(2048),
              createdAt: now,
            ),
          );
    }
  }

  Future<void> seedLinkedAccountant({
    String accountantId = 'acc-a',
    String name = 'Escritório A',
    String crc = 'CRC-SP 111111/O-1',
    String code = 'DEDUZ-A',
    String status = AccountantLinkStatusValues.linked,
  }) async {
    signedInUser = testUser;
    await db.accountantLinkDao.upsertState(
      AccountantLinkStateCompanion.insert(
        clientUid: const Value('client-uid-1'),
        activeAccountantId: Value(accountantId),
        accountantName: Value(name),
        accountantCrc: Value(crc),
        inviteCode: Value(code),
        consentVersion: const Value(
          AccountantLinkService.currentConsentVersion,
        ),
        consentAcceptedAt: Value(consentAcceptedAt),
        linkedAt: Value(linkedAt),
        lastSyncedAt: Value(linkedAt),
        status: Value(status),
      ),
    );
  }

  void expectNoPaymentOrPricingCopy(WidgetTester tester) {
    final allText = tester
        .widgetList<Text>(find.byType(Text))
        .map((widget) => widget.data ?? widget.textSpan?.toPlainText() ?? '')
        .join('\n')
        .toLowerCase();

    const forbidden = [
      'http://',
      'https://',
      r'r$',
      'stripe',
      'asaas',
      'mercadopago',
      'pagarme',
      'checkout',
      'assinatura',
      'fazer upgrade',
      'assinar plano',
      'plano mensal',
      'plano anual',
    ];

    for (final term in forbidden) {
      expect(
        allText,
        isNot(contains(term)),
        reason: 'Unexpected billing/pricing/URL term "$term" in UI',
      );
    }
  }

  group('extractInviteCodeFromQr', () {
    test('normalizes plain codes, custom schemes, and HTTPS invite URLs', () {
      expect(extractInviteCodeFromQr('DEDUZ-SILVA'), 'DEDUZ-SILVA');
      expect(extractInviteCodeFromQr('  deduz-silva \n'), 'DEDUZ-SILVA');
      expect(
        extractInviteCodeFromQr('deduzai://invite/deduz-silva'),
        'DEDUZ-SILVA',
      );
      expect(
        extractInviteCodeFromQr('deduzai://invite?code=deduz-silva'),
        'DEDUZ-SILVA',
      );
      expect(
        extractInviteCodeFromQr('https://deduzai.app/invite/DEDUZ-SILVA'),
        'DEDUZ-SILVA',
      );
      expect(
        extractInviteCodeFromQr(
          'https://deduzai.app/invite/DEDUZ-SILVA?code=deduz-vip',
        ),
        'DEDUZ-VIP',
      );
      expect(
        extractInviteCodeFromQr('https://deduzai.app/invite?code=deduz-silva'),
        'DEDUZ-SILVA',
      );
      expect(extractInviteCodeFromQr('   '), isNull);
      expect(extractInviteCodeFromQr('https://deduzai.app/invite/'), isNull);
      expect(extractInviteCodeFromQr('mailto:contato@deduzai.app'), isNull);
    });
  });

  group('MyAccountantScreen', () {
    testWidgets(
      'unlinked state displays optional offline copy and Vincular contador '
      'with zero cloud calls',
      (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Meu Contador'), findsOneWidget);
        expect(find.text('Vincular contador'), findsOneWidget);
        expect(
          find.textContaining('100% opcional'),
          findsOneWidget,
        );
        expectNoPaymentOrPricingCopy(tester);

        verifyZeroInteractions(functionsGateway);
        verifyZeroInteractions(syncGateway);
        verifyZeroInteractions(reviewGateway);
      },
    );

    testWidgets(
      'displays invite validation errors inline with zero payment URLs or '
      'upgrade CTAs and handles QR scanner fallback gracefully',
      (tester) async {
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-404'),
        ).thenThrow(
          const AccountantLinkException(
            reason: AccountantLinkErrorReason.notFound,
            userMessage: 'Código de contador não encontrado.',
          ),
        );
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-INACTIVE'),
        ).thenThrow(
          const AccountantLinkException(
            reason: AccountantLinkErrorReason.inactivePlan,
            userMessage:
                'Este contador não está com o plano ativo no momento.',
          ),
        );
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-FULL'),
        ).thenThrow(
          const AccountantLinkException(
            reason: AccountantLinkErrorReason.capacityReached,
            userMessage:
                'Este escritório atingiu o limite de clientes no momento. '
                'Entre em contato com seu contador.',
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Vincular contador'));
        await tester.pumpAndSettle();

        // Opening QR scanner in headless test renders fallback cleanly.
        await tester.tap(find.byTooltip('Escanear QR code'));
        await tester.pumpAndSettle();
        expect(find.text('Escanear QR code'), findsOneWidget);
        expect(find.text('Digitar código manualmente'), findsOneWidget);
        await tester.tap(find.text('Digitar código manualmente'));
        await tester.pumpAndSettle();

        for (final entry in const [
          ('DEDUZ-404', 'Código de contador não encontrado.'),
          (
            'DEDUZ-INACTIVE',
            'Este contador não está com o plano ativo no momento.',
          ),
          (
            'DEDUZ-FULL',
            'Este escritório atingiu o limite de clientes no momento. '
                'Entre em contato com seu contador.',
          ),
        ]) {
          await tester.enterText(find.byType(TextField), entry.$1);
          await tester.tap(find.text('Verificar código'));
          await tester.pumpAndSettle();

          expect(find.text(entry.$2), findsOneWidget);
          expectNoPaymentOrPricingCopy(tester);
        }

        verifyNever(
          () => functionsGateway.linkAccountant(
            code: any(named: 'code'),
            consentVersion: any(named: 'consentVersion'),
          ),
        );
      },
    );

    testWidgets(
      'AccountantSignInSheet on iOS renders Sign in with Apple with equal '
      'height and width alongside Google Sign-In and email section',
      (tester) async {
        await tester.pumpWidget(
          buildApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => showAccountantSignInSheet(
                      context,
                      platformOverride: TargetPlatform.iOS,
                    ),
                    child: const Text('Abrir login'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Abrir login'));
        await tester.pumpAndSettle();

        final appleText = find.text('Continuar com a Apple');
        final googleText = find.text('Continuar com o Google');
        final emailText = find.text('Continuar com e-mail');

        expect(appleText, findsOneWidget);
        expect(googleText, findsOneWidget);
        expect(emailText, findsOneWidget);

        final appleButton = find.ancestor(
          of: appleText,
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        final googleButton = find.ancestor(
          of: googleText,
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        final appleSize = tester.getSize(appleButton);
        final googleSize = tester.getSize(googleButton);

        expect(appleSize.height, googleSize.height);
        expect(appleSize.width, googleSize.width);
        expect(appleSize.height, 48.0);

        // AuthCancelledException keeps sheet open without showing error banner.
        when(
          () => authGateway.signInWithApple(),
        ).thenThrow(const AuthCancelledException());
        await tester.tap(appleText);
        await tester.pumpAndSettle();
        expect(find.text('Continuar com a Apple'), findsOneWidget);
        expect(
          find.text('Autenticação cancelada pelo usuário.'),
          findsNothing,
        );

        // Toggle email/password section cleanly.
        await tester.tap(emailText);
        await tester.pumpAndSettle();
        expect(find.text('E-mail'), findsOneWidget);
        expect(find.text('Senha'), findsOneWidget);
        expect(find.text('Criar conta'), findsOneWidget);
      },
    );

    testWidgets(
      'declining LGPD consent aborts link activation with zero linkAccountant '
      'calls and zero outbox rows',
      (tester) async {
        await seedLocalExpense();
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-SILVA'),
        ).thenAnswer(
          (_) async => const ValidatedAccountantResult(
            accountantId: 'acc-silva',
            displayName: 'Silva Contabilidade',
            crc: 'CRC-SP 123456/O-0',
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Vincular contador'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'deduz-silva');
        await tester.tap(find.text('Verificar código'));
        await tester.pumpAndSettle();

        expect(find.text('Silva Contabilidade'), findsOneWidget);
        expect(find.text('CRC: CRC-SP 123456/O-0'), findsOneWidget);

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Sign-in sheet opens on demand.
        await tester.tap(find.text('Continuar com o Google'));
        await tester.pumpAndSettle();

        // LGPD consent sheet opens with required disclosures.
        final consentSheet = find.byType(LgpdConsentSheet);
        expect(consentSheet, findsOneWidget);
        expect(
          find.descendant(
            of: consentSheet,
            matching: find.textContaining('dados pessoais sensíveis de saúde'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: consentSheet,
            matching: find.textContaining('southamerica-east1'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: consentSheet,
            matching: find.textContaining('Controlador'),
          ),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.descendant(
            of: consentSheet,
            matching: find.textContaining('Operador'),
          ),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.descendant(
            of: consentSheet,
            matching: find.textContaining('Desconectar contador'),
          ),
          findsOneWidget,
        );

        // Decline consent.
        final cancelConsent = find.text('Cancelar').last;
        await tester.ensureVisible(cancelConsent);
        await tester.tap(cancelConsent);
        await tester.pumpAndSettle();

        verifyNever(
          () => functionsGateway.linkAccountant(
            code: any(named: 'code'),
            consentVersion: any(named: 'consentVersion'),
          ),
        );
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(await db.syncOutboxDao.getAll(), isEmpty);
        verifyZeroInteractions(syncGateway);

        // Dismiss flow sheet and verify workspace remains unlinked.
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(find.text('Vincular contador'), findsOneWidget);
      },
    );

    testWidgets(
      'accepting LGPD consent activates link, displays accountant name & CRC, '
      'and triggers backfill + sync',
      (tester) async {
        await seedLocalExpense();
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-SILVA'),
        ).thenAnswer(
          (_) async => const ValidatedAccountantResult(
            accountantId: 'acc-silva',
            displayName: 'Silva Contabilidade',
            crc: 'CRC-SP 123456/O-0',
          ),
        );
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-SILVA',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).thenAnswer(
          (_) async => LinkAccountantResult(
            activeAccountantId: 'acc-silva',
            displayName: 'Silva Contabilidade',
            crc: 'CRC-SP 123456/O-0',
            consentVersion: AccountantLinkService.currentConsentVersion,
            linkedAt: linkedAt,
            consentAcceptedAt: consentAcceptedAt,
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Vincular contador'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'DEDUZ-SILVA');
        await tester.tap(find.text('Verificar código'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuar com o Google'));
        await tester.pumpAndSettle();

        final acceptButton = find.text('Concordar e conectar');
        await tester.ensureVisible(acceptButton);
        await tester.tap(acceptButton);
        await tester.pumpAndSettle();

        verify(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-SILVA',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).called(1);
        verify(
          () => syncGateway.upsertExpense(
            clientUid: 'client-uid-1',
            expenseId: 'exp-1',
            data: any(named: 'data'),
          ),
        ).called(1);
        verify(() => reviewGateway.watchReviews('client-uid-1')).called(1);

        expect(find.text('Silva Contabilidade'), findsOneWidget);
        expect(find.text('CRC-SP 123456/O-0'), findsOneWidget);
        expect(find.text('Tudo sincronizado'), findsOneWidget);
        expect(find.text('Sincronizar agora'), findsOneWidget);
        expect(find.text('Trocar de contador'), findsOneWidget);
        expect(find.text('Desconectar contador'), findsOneWidget);
        expect(find.text('Excluir conta na nuvem'), findsOneWidget);
        expectNoPaymentOrPricingCopy(tester);
      },
    );

    testWidgets(
      'switching accountant updates active link while preserving local '
      'expenses',
      (tester) async {
        await seedLocalExpense(description: 'Exame laboratorial');
        await seedLinkedAccountant();
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          reviewedAt: linkedAt,
        );

        when(
          () => functionsGateway.validateInviteCode('DEDUZ-B'),
        ).thenAnswer(
          (_) async => const ValidatedAccountantResult(
            accountantId: 'acc-b',
            displayName: 'Escritório B',
            crc: 'CRC-RJ 222222/O-2',
          ),
        );
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-B',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).thenAnswer(
          (_) async => LinkAccountantResult(
            activeAccountantId: 'acc-b',
            displayName: 'Escritório B',
            crc: 'CRC-RJ 222222/O-2',
            consentVersion: AccountantLinkService.currentConsentVersion,
            linkedAt: DateTime(2026, 4, 15, 9),
            consentAcceptedAt: DateTime(2026, 4, 15, 8, 59),
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Escritório A'), findsOneWidget);

        await tester.tap(find.text('Trocar de contador'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'DEDUZ-B');
        await tester.tap(find.text('Verificar código'));
        await tester.pumpAndSettle();

        expect(find.text('Confirmar troca para este contador'), findsOneWidget);
        expect(find.text('Escritório B'), findsOneWidget);
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        final acceptButton = find.text('Concordar e conectar');
        await tester.ensureVisible(acceptButton);
        await tester.tap(acceptButton);
        await tester.pumpAndSettle();

        expect(find.text('Escritório B'), findsOneWidget);
        expect(find.text('CRC-RJ 222222/O-2'), findsOneWidget);

        // Prior accountant reviews are cleared while local expenses remain.
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);
        final localExpenses = await db.expenseDao.getAll();
        expect(localExpenses, hasLength(1));
        expect(localExpenses.single.description, 'Exame laboratorial');
      },
    );

    testWidgets(
      'Desconectar contador confirmation calls unlinkAccountant, clears '
      'cached reviews, and retains 100% of local expenses and receipts',
      (tester) async {
        await seedLocalExpense(
          description: 'Consulta odontológica',
          withReceipt: true,
        );
        await seedLinkedAccountant();
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.approved,
          reviewedAt: linkedAt,
        );
        when(
          () => functionsGateway.unlinkAccountant(),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Desconectar contador'));
        await tester.pumpAndSettle();

        expect(find.text('Desconectar contador?'), findsOneWidget);
        expect(
          find.textContaining('100% das suas despesas, comprovantes'),
          findsOneWidget,
        );

        await tester.tap(find.text('Desconectar'));
        await tester.pumpAndSettle();

        verify(() => functionsGateway.unlinkAccountant()).called(1);
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);
        expect(await db.syncOutboxDao.getAll(), isEmpty);

        // 100% of local fiscal records and receipts remain intact offline.
        final expenses = await db.expenseDao.getAll();
        expect(expenses, hasLength(1));
        expect(expenses.single.description, 'Consulta odontológica');
        expect(await db.receiptDao.findById('rec-exp-1'), isNotNull);

        expect(find.text('Vincular contador'), findsOneWidget);
      },
    );

    testWidgets(
      'displays authExpired banner with re-auth recovery and permanent '
      'outbox failures without crashing',
      (tester) async {
        await seedLinkedAccountant(
          status: AccountantLinkStatusValues.authExpired,
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'receipt',
          entityId: 'rec-big',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );
        final outbox = await db.syncOutboxDao.getAll();
        await db.syncOutboxDao.markPermanentFailure(
          id: outbox.single.id,
          error:
              'Arquivo excede o limite de envio na nuvem (10 MB para imagens, '
              '20 MB para PDFs).',
          now: linkedAt,
        );

        when(
          () => authGateway.reauthenticateWithGoogle(),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Sessão expirada'), findsOneWidget);
        expect(find.text('Entrar novamente'), findsOneWidget);
        expect(
          find.textContaining('Arquivo excede o limite de envio na nuvem'),
          findsOneWidget,
        );

        await tester.tap(find.text('Entrar novamente'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuar com o Google'));
        await tester.pumpAndSettle();

        verify(() => authGateway.reauthenticateWithGoogle()).called(1);
        verify(() => reviewGateway.watchReviews('client-uid-1')).called(1);
        expect(find.text('Sessão expirada'), findsNothing);
      },
    );

    testWidgets(
      'Sincronizar agora shows progress banner while syncing and refreshes '
      'reviews',
      (tester) async {
        await seedLocalExpense(description: 'Consulta anual');
        await seedLinkedAccountant();
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{"description":"Consulta anual"}',
          now: linkedAt,
        );

        final uploadCompleter = Completer<void>();
        when(
          () => syncGateway.upsertExpense(
            clientUid: 'client-uid-1',
            expenseId: 'exp-1',
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) => uploadCompleter.future);

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.text('Pendente de envio: 1'), findsOneWidget);

        await tester.tap(find.text('Sincronizar agora'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));

        expect(find.text('Enviando dados... 0/1'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        uploadCompleter.complete();
        await tester.pumpAndSettle();

        expect(find.text('Enviando dados... 0/1'), findsNothing);
        expect(find.text('Tudo sincronizado'), findsOneWidget);
        verify(() => reviewGateway.fetchReviews('client-uid-1')).called(1);
      },
    );
  });
}
