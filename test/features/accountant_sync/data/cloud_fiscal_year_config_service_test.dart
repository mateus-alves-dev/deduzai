import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/data/cloud_fiscal_year_config_service.dart';
import 'package:deduzai/features/accountant_sync/domain/models/cloud_fiscal_year_config.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSyncCloudGateway extends Mock implements SyncCloudGateway {}

void main() {
  late AppDatabase db;
  late MockSyncCloudGateway gateway;
  late CloudFiscalYearConfigService service;

  setUp(() {
    FiscalYearTaxConfig.clearCloudOverrides();
    addTearDown(FiscalYearTaxConfig.clearCloudOverrides);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    gateway = MockSyncCloudGateway();
    service = CloudFiscalYearConfigService(db.accountantLinkDao, gateway);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedLinked() => db.accountantLinkDao.upsertState(
    AccountantLinkStateCompanion.insert(
      clientUid: const Value('uid-1'),
      activeAccountantId: const Value('acc-1'),
      status: const Value(AccountantLinkStatusValues.linked),
    ),
  );

  group('CloudFiscalYearConfigService', () {
    test(
      'unlinked user performs zero cloud calls and keeps bundled V1 parameters',
      () async {
        final bundledBefore = FiscalYearTaxConfig.resolve(2026);
        final fetched = await service.refreshIfLinked(2026);

        expect(fetched, isNull);
        verifyZeroInteractions(gateway);

        final resolved = FiscalYearTaxConfig.resolve(2026);
        expect(resolved.effectiveYear, bundledBefore.effectiveYear);
        expect(resolved.isProvisional, isTrue);
        expect(
          resolved.config.categoryCapsInCents[DeductionCategory.educacao],
          356150,
        );
        expect(resolved.config.dependentDeductionInCents, 227508);
        expect(FiscalYearTaxConfig.supportedYears, [2023, 2024, 2025, 2026]);
      },
    );

    test(
      'linked user with valid cloud config overrides resolved parameters '
      'and supports new fiscal years',
      () async {
        await seedLinked();

        const cloud2027 = CloudFiscalYearConfig(
          year: 2027,
          educationCapInCents: 410000,
          pgblRatePercent: 12,
          dependentDeductionInCents: 250000,
          simplifiedDiscountRatePercent: 25,
          simplifiedDiscountCapInCents: 1800000,
          brackets: [
            CloudTaxBracket(
              upperLimitInCents: 3000000,
              ratePercent: 0,
              deductionInCents: 0,
            ),
            CloudTaxBracket(
              ratePercent: 27.5,
              deductionInCents: 1100000,
            ),
          ],
        );

        when(
          () => gateway.fetchFiscalYearConfig(2027),
        ).thenAnswer((_) async => cloud2027);

        final updated = await service.refreshIfLinked(2027);
        expect(updated, isNotNull);
        verify(() => gateway.fetchFiscalYearConfig(2027)).called(1);

        final resolved2027 = FiscalYearTaxConfig.resolve(2027);
        expect(resolved2027.effectiveYear, 2027);
        expect(resolved2027.isFallback, isFalse);
        expect(resolved2027.isProvisional, isFalse);
        expect(
          resolved2027.config.categoryCapsInCents[DeductionCategory.educacao],
          410000,
        );
        expect(resolved2027.config.dependentDeductionInCents, 250000);
        expect(resolved2027.config.simplifiedDiscountRatePercent, 25);
        expect(resolved2027.config.simplifiedDiscountCapInCents, 1800000);
        expect(resolved2027.config.brackets, hasLength(2));
        expect(
          FiscalYearTaxConfig.supportedYears,
          [2023, 2024, 2025, 2026, 2027],
        );

        // Bundled years remain unchanged when not overridden.
        expect(
          FiscalYearTaxConfig.forExactYear(2025)!.dependentDeductionInCents,
          227508,
        );
      },
    );

    test(
      'linked user with offline exception falls back silently to bundled V1 '
      'parameters',
      () async {
        await seedLinked();

        when(
          () => gateway.fetchFiscalYearConfig(2026),
        ).thenThrow(Exception('offline'));

        final fetched = await service.refreshIfLinked(2026);
        expect(fetched, isNull);
        verify(() => gateway.fetchFiscalYearConfig(2026)).called(1);

        final resolved = FiscalYearTaxConfig.resolve(2026);
        expect(resolved.effectiveYear, 2026);
        expect(resolved.isProvisional, isTrue);
        expect(
          resolved.config.categoryCapsInCents[DeductionCategory.educacao],
          356150,
        );
        expect(resolved.config.dependentDeductionInCents, 227508);
      },
    );

    test(
      'ignores invalid cloud config with empty brackets or negative caps',
      () async {
        await seedLinked();

        when(() => gateway.fetchFiscalYearConfig(2026)).thenAnswer(
          (_) async => const CloudFiscalYearConfig(
            year: 2026,
            educationCapInCents: -1,
            pgblRatePercent: 12,
            dependentDeductionInCents: 227508,
            brackets: [],
          ),
        );

        final fetched = await service.refreshIfLinked(2026);
        expect(fetched, isNull);

        final resolved = FiscalYearTaxConfig.resolve(2026);
        expect(
          resolved.config.categoryCapsInCents[DeductionCategory.educacao],
          356150,
        );
        expect(resolved.config.brackets, hasLength(5));
      },
    );
  });
}
