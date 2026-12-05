import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:deduzai/features/tax_readiness/domain/tax_readiness_audit_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = TaxReadinessAuditService();
  const year = 2025;

  Expense makeExpense({
    required String id,
    DateTime? date,
    DeductionCategory category = DeductionCategory.saude,
    int amountInCents = 15000,
    String description = 'Consulta médica',
    String? receiptPath,
    String? beneficiario = 'Clínica Exemplo',
    String? cnpj = '12.345.678/0001-90',
    DateTime? createdAt,
    DateTime? deletedAt,
  }) {
    final effectiveDate = date ?? DateTime(year, 6, 15, 10);
    return Expense(
      id: id,
      date: effectiveDate,
      category: category.name,
      amountInCents: amountInCents,
      description: description,
      receiptPath: receiptPath,
      beneficiario: beneficiario,
      cnpj: cnpj,
      origem: 'MANUAL',
      createdAt: createdAt ?? effectiveDate,
      deletedAt: deletedAt,
    );
  }

  RecurringExpense makeRecurring({
    required String id,
    required DateTime nextDueDate,
    DateTime? referenceDate,
    RecurrenceFrequency frequency = RecurrenceFrequency.mensal,
    int? dayOfMonth,
    bool isActive = true,
    DateTime? deletedAt,
    String description = 'Plano de Saúde',
    int amountInCents = 85000,
    DeductionCategory category = DeductionCategory.saude,
  }) {
    final refDate = referenceDate ?? nextDueDate;
    return RecurringExpense(
      id: id,
      description: description,
      amountInCents: amountInCents,
      category: category.name,
      frequency: frequency.value,
      dayOfMonth: dayOfMonth ?? refDate.day,
      referenceDate: refDate,
      nextDueDate: nextDueDate,
      isActive: isActive,
      createdAt: refDate,
      deletedAt: deletedAt,
    );
  }

  group('Fiscal-year audit scope', () {
    test('excludes expenses from other fiscal years', () {
      final exp2024 = makeExpense(
        id: 'e2024',
        date: DateTime(2024, 12, 31, 23, 59),
        cnpj: null,
        beneficiario: null,
      );
      final exp2025 = makeExpense(
        id: 'e2025',
        date: DateTime(2025, 3, 10),
      );
      final exp2026 = makeExpense(
        id: 'e2026',
        date: DateTime(2026),
        cnpj: null,
        beneficiario: null,
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp2024, exp2025, exp2026],
        receiptPathsByExpenseId: {
          'e2025': ['/receipts/2025.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (p) => p == '/receipts/2025.jpg',
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.evaluatedExpenseCount, 1);
      expect(report.missingReceipts, isEmpty);
      expect(report.missingProviderInfo, isEmpty);
      expect(report.score, 100);
      expect(report.isReady, isTrue);
    });

    test('excludes soft-deleted expenses from all checks and scoring', () {
      final active = makeExpense(id: 'active', date: DateTime(2025, 5, 10));
      final deleted = makeExpense(
        id: 'deleted',
        date: DateTime(2025, 5, 10),
        cnpj: null,
        beneficiario: null,
        deletedAt: DateTime(2025, 5, 11),
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [active, deleted],
        receiptPathsByExpenseId: {
          'active': ['/receipts/active.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (p) => p == '/receipts/active.jpg',
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.evaluatedExpenseCount, 1);
      expect(report.missingReceipts, isEmpty);
      expect(report.missingProviderInfo, isEmpty);
      expect(report.duplicateGroups, isEmpty);
      expect(report.score, 100);
      expect(report.isReady, isTrue);
    });
  });

  group('Missing or inaccessible receipt detection', () {
    test('flags expense with no receipt in DB and no legacy receiptPath', () {
      final exp = makeExpense(id: 'e1');

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingReceipts, hasLength(1));
      expect(report.missingReceipts.first.expense.id, 'e1');
      expect(
        report.missingReceipts.first.reason,
        MissingReceiptReason.noReceiptAttached,
      );
    });

    test('flags expense when attached receipt file is missing on disk', () {
      final exp = makeExpense(id: 'e1');

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: {
          'e1': ['/missing/path.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => false,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingReceipts, hasLength(1));
      expect(
        report.missingReceipts.first.reason,
        MissingReceiptReason.fileMissingOnDisk,
      );
    });

    test('passes with legacy receiptPath when file exists on disk', () {
      final exp = makeExpense(id: 'e1', receiptPath: '/legacy/r1.jpg');

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (p) => p == '/legacy/r1.jpg',
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingReceipts, isEmpty);
      expect(report.isReady, isTrue);
    });

    test('passes when at least one of multiple receipt files exists', () {
      final exp = makeExpense(id: 'e1', receiptPath: '/legacy/missing.jpg');

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: {
          'e1': ['/db/missing.jpg', '/db/valid.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (p) => p == '/db/valid.jpg',
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingReceipts, isEmpty);
    });

    test('treats blank whitespace receipt paths as noReceiptAttached', () {
      final exp = makeExpense(id: 'e1', receiptPath: '   ');

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: {
          'e1': ['  '],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingReceipts, hasLength(1));
      expect(
        report.missingReceipts.first.reason,
        MissingReceiptReason.noReceiptAttached,
      );
    });
  });

  group('Provider identification check for Saúde and Educação', () {
    test('flags Saúde expense missing CNPJ (null or whitespace)', () {
      final expNull = makeExpense(id: 'e1', cnpj: null);
      final expBlank = makeExpense(
        id: 'e2',
        date: DateTime(2025, 6, 16),
        cnpj: '   ',
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [expNull, expBlank],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
          'e2': ['/r2.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingProviderInfo, hasLength(2));
      for (final issue in report.missingProviderInfo) {
        expect(issue.missingCnpj, isTrue);
        expect(issue.missingBeneficiario, isFalse);
      }
    });

    test('flags Educação expense missing beneficiary name', () {
      final exp = makeExpense(
        id: 'e1',
        category: DeductionCategory.educacao,
        beneficiario: '  ',
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingProviderInfo, hasLength(1));
      expect(report.missingProviderInfo.first.missingCnpj, isFalse);
      expect(report.missingProviderInfo.first.missingBeneficiario, isTrue);
    });

    test('flags Saúde expense missing both CNPJ and beneficiary once', () {
      final exp = makeExpense(
        id: 'e1',
        cnpj: null,
        beneficiario: null,
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [exp],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingProviderInfo, hasLength(1));
      expect(report.missingProviderInfo.first.missingCnpj, isTrue);
      expect(report.missingProviderInfo.first.missingBeneficiario, isTrue);
    });

    test('passes complete Saúde and Educação expenses', () {
      final saude = makeExpense(id: 'e1');
      final educacao = makeExpense(
        id: 'e2',
        date: DateTime(2025, 7, 10),
        category: DeductionCategory.educacao,
        cnpj: '98.765.432/0001-10',
        beneficiario: 'Universidade Exemplo',
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [saude, educacao],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
          'e2': ['/r2.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingProviderInfo, isEmpty);
      expect(report.isReady, isTrue);
    });

    test('exempts all non-Saúde and non-Educação categories', () {
      const exemptCategories = [
        DeductionCategory.pensaoAlimenticia,
        DeductionCategory.previdenciaPrivada,
        DeductionCategory.dependentes,
        DeductionCategory.previdenciaSocial,
        DeductionCategory.doacoesIncentivadas,
        DeductionCategory.livroCaixa,
      ];

      final expenses = [
        for (var i = 0; i < exemptCategories.length; i++)
          makeExpense(
            id: 'exempt-$i',
            date: DateTime(2025, 1, i + 1),
            category: exemptCategories[i],
            cnpj: null,
            beneficiario: null,
          ),
      ];
      final receiptMap = {
        for (final e in expenses) e.id: ['/r/${e.id}.jpg'],
      };

      final report = service.audit(
        fiscalYear: year,
        expenses: expenses,
        receiptPathsByExpenseId: receiptMap,
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.missingProviderInfo, isEmpty);
      expect(report.score, 100);
      expect(report.isReady, isTrue);
    });
  });

  group('Pending recurring expense detection', () {
    test('flags active template with overdue occurrences in fiscal year', () {
      final template = makeRecurring(
        id: 'rec-1',
        referenceDate: DateTime(2025, 1, 10),
        nextDueDate: DateTime(2025, 3, 10),
      );

      final report = service.audit(
        fiscalYear: 2025,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [template],
        fileExists: (_) => true,
        asOf: DateTime(2025, 5, 15),
      );

      expect(report.pendingRecurring, hasLength(1));
      expect(report.pendingRecurring.first.template.id, 'rec-1');
      expect(report.pendingRecurring.first.occurrenceCount, 3);
      expect(
        report.pendingRecurring.first.dueDates,
        [DateTime(2025, 3, 10), DateTime(2025, 4, 10), DateTime(2025, 5, 10)],
      );
      expect(report.isEmpty, isFalse);
      expect(report.score, 0);
    });

    test('past fiscal year caps recurring evaluation at December 31', () {
      final template = makeRecurring(
        id: 'rec-2025',
        referenceDate: DateTime(2025, 1, 15),
        nextDueDate: DateTime(2025, 11, 15),
      );

      final report = service.audit(
        fiscalYear: 2025,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [template],
        fileExists: (_) => true,
        asOf: DateTime(2026, 3, 20),
      );

      expect(report.pendingRecurring, hasLength(1));
      expect(report.pendingRecurring.first.occurrenceCount, 2);
      expect(
        report.pendingRecurring.first.dueDates,
        [DateTime(2025, 11, 15), DateTime(2025, 12, 15)],
      );
    });

    test('ignores inactive, soft-deleted, and future templates', () {
      final inactive = makeRecurring(
        id: 'inactive',
        nextDueDate: DateTime(2025, 2, 10),
        isActive: false,
      );
      final deleted = makeRecurring(
        id: 'deleted',
        nextDueDate: DateTime(2025, 2, 10),
        deletedAt: DateTime(2025, 2, 11),
      );
      final futureDue = makeRecurring(
        id: 'future-due',
        nextDueDate: DateTime(2025, 8, 10),
      );
      final nextYearDue = makeRecurring(
        id: 'next-year',
        nextDueDate: DateTime(2026, 1, 5),
      );

      final report = service.audit(
        fiscalYear: 2025,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [inactive, deleted, futureDue, nextYearDue],
        fileExists: (_) => true,
        asOf: DateTime(2025, 6),
      );

      expect(report.pendingRecurring, isEmpty);
      expect(report.isEmpty, isTrue);
    });

    test('skips pending recurring checks for a future fiscal year', () {
      final template = makeRecurring(
        id: 'rec-1',
        nextDueDate: DateTime(2025, 1, 10),
      );

      final report = service.audit(
        fiscalYear: 2026,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [template],
        fileExists: (_) => true,
        asOf: DateTime(2025, 6),
      );

      expect(report.pendingRecurring, isEmpty);
      expect(report.isEmpty, isTrue);
    });

    test('weekly recurring template counts all 53 occurrences in a year', () {
      final weekly = makeRecurring(
        id: 'weekly',
        referenceDate: DateTime(2025),
        nextDueDate: DateTime(2025),
        frequency: RecurrenceFrequency.semanal,
      );

      final report = service.audit(
        fiscalYear: 2025,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [weekly],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.pendingRecurring, hasLength(1));
      expect(report.pendingRecurring.first.occurrenceCount, 53);
    });
  });

  group('Potential duplicate expense detection', () {
    test('groups two matching expenses on the same calendar day', () {
      final older = makeExpense(
        id: 'e1',
        date: DateTime(2025, 4, 10, 9),
        amountInCents: 25000,
        createdAt: DateTime(2025, 4, 10, 9),
      );
      final newer = makeExpense(
        id: 'e2',
        date: DateTime(2025, 4, 10, 18, 30),
        amountInCents: 25000,
        createdAt: DateTime(2025, 4, 10, 18, 30),
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [older, newer],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
          'e2': ['/r2.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.duplicateGroups, hasLength(1));
      final group = report.duplicateGroups.first;
      expect(group.date, DateTime(2025, 4, 10));
      expect(group.amountInCents, 25000);
      expect(group.category, DeductionCategory.saude);
      expect(group.expenses.map((e) => e.id).toList(), ['e2', 'e1']);
    });

    test('groups three matching expenses into a single group', () {
      final e1 = makeExpense(
        id: 'e1',
        date: DateTime(2025, 4, 10, 8),
        createdAt: DateTime(2025, 4, 10, 8),
      );
      final e2 = makeExpense(
        id: 'e2',
        date: DateTime(2025, 4, 10, 12),
        createdAt: DateTime(2025, 4, 10, 12),
      );
      final e3 = makeExpense(
        id: 'e3',
        date: DateTime(2025, 4, 10, 16),
        createdAt: DateTime(2025, 4, 10, 16),
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [e1, e2, e3],
        receiptPathsByExpenseId: {
          'e1': ['/r1.jpg'],
          'e2': ['/r2.jpg'],
          'e3': ['/r3.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.duplicateGroups, hasLength(1));
      expect(report.duplicateGroups.first.expenses, hasLength(3));
      expect(
        report.duplicateGroups.first.expenses.map((e) => e.id).toList(),
        ['e3', 'e2', 'e1'],
      );
    });

    test('does not flag expenses differing by date, amount, or category', () {
      final base = makeExpense(
        id: 'base',
        date: DateTime(2025, 4, 10),
        amountInCents: 20000,
      );
      final diffDay = makeExpense(
        id: 'diff-day',
        date: DateTime(2025, 4, 11),
        amountInCents: 20000,
      );
      final diffAmount = makeExpense(
        id: 'diff-amount',
        date: DateTime(2025, 4, 10),
        amountInCents: 20001,
      );
      final diffCat = makeExpense(
        id: 'diff-cat',
        date: DateTime(2025, 4, 10),
        amountInCents: 20000,
        category: DeductionCategory.educacao,
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [base, diffDay, diffAmount, diffCat],
        receiptPathsByExpenseId: {
          'base': ['/r1.jpg'],
          'diff-day': ['/r2.jpg'],
          'diff-amount': ['/r3.jpg'],
          'diff-cat': ['/r4.jpg'],
        },
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.duplicateGroups, isEmpty);
      expect(report.score, 100);
    });
  });

  group('Readiness score calculation', () {
    test(
      'returns neutral empty state when no expenses and no pending recurring',
      () {
      final report = service.audit(
        fiscalYear: year,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.isEmpty, isTrue);
      expect(report.score, 100);
      expect(report.totalIssues, 0);
      expect(report.isReady, isFalse);
      expect(report.hasIssues, isFalse);
    });

    test('reduces score proportionally and stays bounded for multi-issue items',
        () {
      final bad1 = makeExpense(
        id: 'b1',
        date: DateTime(2025, 5, 1, 9),
        cnpj: null,
        beneficiario: null,
      );
      final bad2 = makeExpense(
        id: 'b2',
        date: DateTime(2025, 5, 1, 14),
        cnpj: null,
        beneficiario: null,
      );

      final report = service.audit(
        fiscalYear: year,
        expenses: [bad1, bad2],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => false,
        asOf: DateTime(2025, 12, 31),
      );

      // Checks: 2 receipts (2 failed) + 2 provider (2 failed) + 2 dup (1 fail)
      // Total = 6, failed = 5 => round((1/6)*100) = 17
      expect(report.score, 17);
      expect(report.score, inInclusiveRange(0, 100));
      expect(report.totalIssues, 5); // 2 receipts + 2 provider + 1 dup group
      expect(report.isReady, isFalse);
      expect(report.hasIssues, isTrue);
    });

    test('caps score at 99 when any issue remains despite rounding to 100', () {
      // 100 complete Saúde expenses => 300 checks (100 receipt + 100 provider
      // + 100 dup). Failing 1 check gives 299/300 = 99.67% -> rounds to 100,
      // which must be clamped to 99.
      final expenses = [
        for (var i = 0; i < 100; i++)
          makeExpense(
            id: 'e-$i',
            date: DateTime(2025).add(Duration(days: i)),
            amountInCents: 10000 + i,
          ),
      ];
      final receiptMap = {
        // Omit receipt for e-0 only
        for (var i = 1; i < 100; i++) 'e-$i': ['/r/$i.jpg'],
      };

      final report = service.audit(
        fiscalYear: year,
        expenses: expenses,
        receiptPathsByExpenseId: receiptMap,
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2025, 12, 31),
      );

      expect(report.totalIssues, 1);
      expect(report.score, 99);
      expect(report.isReady, isFalse);
    });
  });
}
