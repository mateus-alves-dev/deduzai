import 'dart:async';

import 'package:deduzai/app/app.dart';
import 'package:deduzai/app/router.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/expense_entry/data/share_intake_service.dart';
import 'package:deduzai/features/expense_entry/presentation/screens/expense_form_screen.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _AuthService extends Mock implements BiometricAuthService {}

class _ShareService extends Fake implements ShareIntakeService {
  final received = <SharedFilePayload>[];
  Completer<void>? processing;

  @override
  Future<SharedReceipt> process(
    SharedFilePayload payload, {
    Future<bool> Function()? onTimeout,
  }) async {
    received.add(payload);
    final error = payload.error;
    if (error != null) throw error;
    await processing?.future;
    return (
      receipt: OcrResult(
        imagePath: payload.path!,
        mimeType: payload.mimeType!,
        originalFileName: payload.fileName,
        fromImport: true,
        status: OcrStatus.partial,
        valor: 18000,
      ),
      hadExtraFiles: payload.extraFileCount > 0,
    );
  }
}

void main() {
  const channel = 'br.com.skillo.deduzai/share_intake';
  const open = MethodChannel(channel);
  const stream = MethodChannel('$channel/events');
  const codec = StandardMethodCodec();
  const pdf = {
    'path': '/fixture/nota.pdf',
    'mimeType': 'application/pdf',
    'fileName': 'nota.pdf',
  };
  late AppDatabase db;
  late _ShareService service;
  late TestDefaultBinaryMessenger messenger;
  Map<String, Object>? initial;
  var initialCalls = 0;

  setUpAll(() => initializeDateFormatting('pt_BR'));
  setUp(() {
    db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    service = _ShareService();
    initial = null;
    initialCalls = 0;
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(open, (call) async {
            expect(call.method, 'getInitialSharedFile');
            initialCalls++;
            return initial;
          })
          ..setMockMethodCallHandler(stream, (_) async => null);
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(open, null)
        ..setMockMethodCallHandler(stream, null);
    });
  });

  Future<void> send(Map<String, Object> payload) async {
    await messenger.handlePlatformMessage(
      stream.name,
      codec.encodeSuccessEnvelope(payload),
      null,
    );
  }

  Future<ProviderContainer> launch(
    WidgetTester tester, {
    _AuthService? auth,
    bool onboarded = true,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        shareIntakeServiceProvider.overrideWithValue(service),
        initialAppLockConfigProvider.overrideWithValue(
          InitialAppLockConfig(enabled: auth != null),
        ),
        initialOnboardingCompletedProvider.overrideWithValue(onboarded),
        if (auth != null) biometricAuthServiceProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DeduzAiApp(),
      ),
    );
    return container;
  }

  testWidgets('cold start shows progress and consumes the payload once', (
    tester,
  ) async {
    initial = pdf;
    service.processing = Completer<void>();
    final container = await launch(tester);
    await tester.pump();
    expect(initialCalls, 1);
    expect(find.text('Lendo comprovante…'), findsOneWidget);
    expect(find.byType(ExpenseFormScreen), findsNothing);

    service.processing!.complete();
    await tester.pumpAndSettle();
    expect(find.text('nota.pdf'), findsOneWidget);
    expect(find.text('180,00'), findsOneWidget);
    container.read(routerProvider).pop();
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(initialCalls, 1);
    expect(service.received, hasLength(1));
    expect(find.byType(ExpenseFormScreen), findsNothing);
  });

  testWidgets(
    'warm shares are queued until foreground and display the extra-file notice',
    (tester) async {
      await launch(tester);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await send({...pdf, 'extraFileCount': 2});
      await tester.pump();
      expect(service.received, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(service.received, hasLength(1));
      expect(find.text('nota.pdf'), findsOneWidget);
      expect(
        find.text('Apenas o primeiro comprovante foi importado.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('unsupported payload produces a message without navigating', (
    tester,
  ) async {
    await launch(tester);
    await tester.pumpAndSettle();
    await send({'error': 'unsupported'});
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormScreen), findsNothing);
    expect(find.text(ShareIntakeException.unsupported.message), findsOneWidget);
  });

  testWidgets(
    'a locked cold start does not read receipt content before unlock',
    (tester) async {
      initial = pdf;
      final authentication = Completer<BiometricAuthResult>();
      final auth = _AuthService();
      when(auth.authenticate).thenAnswer((_) => authentication.future);
      await launch(tester, auth: auth);
      await tester.pump();
      expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
      expect(service.received, isEmpty);
      expect(find.text('Lendo comprovante…'), findsNothing);
      expect(find.byType(ExpenseFormScreen), findsNothing);

      authentication.complete(BiometricAuthResult.success);
      await tester.pumpAndSettle();
      expect(service.received, hasLength(1));
      expect(find.text('nota.pdf'), findsOneWidget);
    },
  );

  testWidgets('first-run onboarding finishes before processing a share', (
    tester,
  ) async {
    initial = pdf;
    final container = await launch(tester, onboarded: false);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(service.received, isEmpty);

    await container
        .read(onboardingControllerProvider.notifier)
        .completeOnboarding();
    container.read(routerProvider).go('/expenses');
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(service.received, hasLength(1));
    expect(find.text('nota.pdf'), findsOneWidget);
  });
}
