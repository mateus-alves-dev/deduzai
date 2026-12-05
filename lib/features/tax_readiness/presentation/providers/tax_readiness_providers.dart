import 'dart:async';
import 'dart:io';

import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/domain/tax_readiness_audit_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Async filesystem existence check signature, injectable for tests.
typedef ReceiptFileExistsChecker = Future<bool> Function(String path);

/// Pure Dart tax readiness audit service instance.
final taxReadinessAuditServiceProvider = Provider<TaxReadinessAuditService>(
  (ref) => const TaxReadinessAuditService(),
);

/// Injectable file existence checker defaulting to `File(path).exists()`.
final receiptFileExistsCheckerProvider = Provider<ReceiptFileExistsChecker>(
  // ignore: avoid_slow_async_io -- design requires async non-blocking disk I/O
  (ref) => (path) => File(path).exists(),
);

/// Injectable clock for evaluating pending recurring expenses.
final taxReadinessClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Reactive stream of receipt local paths grouped by `expenseId`.
final receiptPathsByExpenseIdProvider =
    StreamProvider<Map<String, List<String>>>(
      (ref) => ref.watch(receiptDaoProvider).watchReceiptPathsByExpenseId(),
    );

/// Reactive pre-filing [TaxReadinessReport] for the given fiscal `year`.
///
/// Combines reactive streams from `expenseDaoProvider.watchByYear(year)`,
/// `receiptDaoProvider.watchReceiptPathsByExpenseId()`, and
/// `recurringExpenseDaoProvider.watchAll()`, deduplicating candidate receipt
/// paths and resolving disk existence asynchronously off the build path.
final StreamProviderFamily<TaxReadinessReport, int> taxReadinessAuditProvider =
    StreamProvider.family<TaxReadinessReport, int>((ref, year) {
      final service = ref.watch(taxReadinessAuditServiceProvider);
      final fileExistsCheck = ref.watch(receiptFileExistsCheckerProvider);
      final clock = ref.watch(taxReadinessClockProvider);

      final expensesStream = ref.watch(expenseDaoProvider).watchByYear(year);
      final receiptsStream = ref
          .watch(receiptDaoProvider)
          .watchReceiptPathsByExpenseId();
      final recurringStream = ref
          .watch(recurringExpenseDaoProvider)
          .watchAll();

      return _combineLatest3(
        expensesStream,
        receiptsStream,
        recurringStream,
      ).asyncMap((tuple) async {
        final (expenses, receiptPaths, recurringTemplates) = tuple;

        final uniquePaths = <String>{};
        for (final expense in expenses) {
          uniquePaths.addAll(
            TaxReadinessAuditService.candidateReceiptPathsFor(
              expense,
              receiptPaths,
            ),
          );
        }

        final existingPaths = <String>{};
        if (uniquePaths.isNotEmpty) {
          final pathList = uniquePaths.toList(growable: false);
          final results = await Future.wait(pathList.map(fileExistsCheck));
          for (var i = 0; i < pathList.length; i++) {
            if (results[i]) {
              existingPaths.add(pathList[i]);
            }
          }
        }

        return service.audit(
          fiscalYear: year,
          expenses: expenses,
          receiptPathsByExpenseId: receiptPaths,
          recurringTemplates: recurringTemplates,
          fileExists: existingPaths.contains,
          asOf: clock(),
        );
      });
    });

Stream<(A, B, C)> _combineLatest3<A, B, C>(
  Stream<A> streamA,
  Stream<B> streamB,
  Stream<C> streamC,
) {
  late StreamController<(A, B, C)> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  StreamSubscription<C>? subC;

  var hasA = false;
  var hasB = false;
  var hasC = false;
  late A latestA;
  late B latestB;
  late C latestC;
  var doneCount = 0;

  void emitIfReady() {
    if (hasA && hasB && hasC && !controller.isClosed) {
      controller.add((latestA, latestB, latestC));
    }
  }

  void onDone() {
    doneCount++;
    if (doneCount == 3 && !controller.isClosed) {
      unawaited(controller.close());
    }
  }

  controller = StreamController<(A, B, C)>(
    onListen: () {
      subA = streamA.listen(
        (v) {
          latestA = v;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
      subB = streamB.listen(
        (v) {
          latestB = v;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
      subC = streamC.listen(
        (v) {
          latestC = v;
          hasC = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
    },
    onCancel: () async {
      await Future.wait([
        if (subA != null) subA!.cancel(),
        if (subB != null) subB!.cancel(),
        if (subC != null) subC!.cancel(),
      ]);
    },
  );

  return controller.stream;
}
