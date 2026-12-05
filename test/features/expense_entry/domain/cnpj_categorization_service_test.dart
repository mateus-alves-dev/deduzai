import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/cnpj_preference_dao.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/cnpj_info.dart';
import 'package:deduzai/features/expense_entry/data/cnpj_api_service.dart';
import 'package:deduzai/features/expense_entry/domain/cnae_category_mapper.dart';
import 'package:deduzai/features/expense_entry/domain/cnpj_categorization_service.dart';
import 'package:deduzai/features/expense_entry/domain/cnpj_lookup_result.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCnpjPreferenceDao extends Mock implements CnpjPreferenceDao {}

class MockCnpjApiService extends Mock implements CnpjApiService {}

void main() {
  group('CnaeCategoryMapper', () {
    test('maps current 4-digit CNAE divisions to expected deduction categories',
        () {
      expect(
        CnaeCategoryMapper.categoryFromCnae(8610),
        DeductionCategory.saude,
      );
      expect(
        CnaeCategoryMapper.categoryFromCnae(8630),
        DeductionCategory.saude,
      );
      expect(
        CnaeCategoryMapper.categoryFromCnae(8511),
        DeductionCategory.educacao,
      );
      expect(
        CnaeCategoryMapper.categoryFromCnae(8531),
        DeductionCategory.educacao,
      );
      expect(
        CnaeCategoryMapper.categoryFromCnae(6511),
        DeductionCategory.previdenciaPrivada,
      );
      expect(
        CnaeCategoryMapper.categoryFromCnae(6612),
        DeductionCategory.previdenciaPrivada,
      );
      expect(CnaeCategoryMapper.categoryFromCnae(4711), isNull);
      expect(CnaeCategoryMapper.categoryFromCnae(0), isNull);
    });
  });

  group('CnpjCategorizationService (unit with mocks)', () {
    late MockCnpjPreferenceDao mockDao;
    late MockCnpjApiService mockApi;
    late CnpjCategorizationService service;

    const cnpj = '12345678000190';

    setUp(() {
      mockDao = MockCnpjPreferenceDao();
      mockApi = MockCnpjApiService();
      service = CnpjCategorizationService(mockDao, mockApi);
    });

    test('suggestCategory returns saved category on hit and null on miss',
        () async {
      when(() => mockDao.getByKey(cnpj)).thenAnswer(
        (_) async => CnpjPreference(
          cnpj: cnpj,
          category: 'educacao',
          updatedAt: DateTime(2025, 5),
        ),
      );
      expect(await service.suggestCategory(cnpj), DeductionCategory.educacao);

      when(() => mockDao.getByKey('99999999000100'))
          .thenAnswer((_) async => null);
      expect(await service.suggestCategory('99999999000100'), isNull);
    });

    test('savePreference persists category via DAO upsert', () async {
      when(() => mockDao.upsert(cnpj, 'saude')).thenAnswer((_) async {});

      await service.savePreference(cnpj, DeductionCategory.saude);

      verify(() => mockDao.upsert(cnpj, 'saude')).called(1);
    });

    test('lookup returns cached preference and skips BrasilAPI', () async {
      when(() => mockDao.getByKey(cnpj)).thenAnswer(
        (_) async => CnpjPreference(
          cnpj: cnpj,
          category: 'saude',
          beneficiario: 'Hospital Central',
          cnaeDescricao: 'Atividades hospitalares',
          updatedAt: DateTime(2025, 5),
        ),
      );

      final result = await service.lookup(cnpj);

      expect(result.isValid, isTrue);
      expect(result.suggestedCategory, DeductionCategory.saude);
      expect(result.beneficiario, 'Hospital Central');
      expect(result.cnaeDescricao, 'Atividades hospitalares');
      verifyNever(() => mockApi.fetchCnpj(any()));
    });

    test(
      'lookup on cache miss fetches API, prefers nomeFantasia over '
      'razaoSocial, and caches mapped category',
      () async {
        when(() => mockDao.getByKey(cnpj)).thenAnswer((_) async => null);
        when(() => mockApi.fetchCnpj(cnpj)).thenAnswer(
          (_) async => const CnpjInfo(
            cnpj: cnpj,
            razaoSocial: 'ESCOLA MODELO LTDA',
            nomeFantasia: 'Colégio Modelo',
            cnaeFiscal: 8511,
            cnaeFiscalDescricao: 'Educação infantil',
          ),
        );
        when(
          () => mockDao.upsert(
            cnpj,
            'educacao',
            beneficiario: 'Colégio Modelo',
            cnaeDescricao: 'Educação infantil',
          ),
        ).thenAnswer((_) async {});

        final result = await service.lookup(cnpj);

        expect(result.isValid, isTrue);
        expect(result.suggestedCategory, DeductionCategory.educacao);
        expect(result.beneficiario, 'Colégio Modelo');
        expect(result.cnaeDescricao, 'Educação infantil');
        verify(
          () => mockDao.upsert(
            cnpj,
            'educacao',
            beneficiario: 'Colégio Modelo',
            cnaeDescricao: 'Educação infantil',
          ),
        ).called(1);
      },
    );

    test(
      'lookup falls back to razaoSocial and caches saude when CNAE is unmapped',
      () async {
        when(() => mockDao.getByKey(cnpj)).thenAnswer((_) async => null);
        when(() => mockApi.fetchCnpj(cnpj)).thenAnswer(
          (_) async => const CnpjInfo(
            cnpj: cnpj,
            razaoSocial: 'COMERCIO DIVERSOS LTDA',
            cnaeFiscal: 4711,
            cnaeFiscalDescricao: 'Comércio varejista',
          ),
        );
        when(
          () => mockDao.upsert(
            cnpj,
            'saude',
            beneficiario: 'COMERCIO DIVERSOS LTDA',
            cnaeDescricao: 'Comércio varejista',
          ),
        ).thenAnswer((_) async {});

        final result = await service.lookup(cnpj);

        expect(result.isValid, isTrue);
        expect(result.suggestedCategory, isNull);
        expect(result.beneficiario, 'COMERCIO DIVERSOS LTDA');
        verify(
          () => mockDao.upsert(
            cnpj,
            'saude',
            beneficiario: 'COMERCIO DIVERSOS LTDA',
            cnaeDescricao: 'Comércio varejista',
          ),
        ).called(1);
      },
    );

    test('lookup returns empty result without caching when API returns null',
        () async {
      when(() => mockDao.getByKey(cnpj)).thenAnswer((_) async => null);
      when(() => mockApi.fetchCnpj(cnpj)).thenAnswer((_) async => null);

      final result = await service.lookup(cnpj);

      expect(result, const CnpjLookupResult());
      expect(result.isValid, isNull);
      verifyNever(
        () => mockDao.upsert(
          any(),
          any(),
          beneficiario: any(named: 'beneficiario'),
          cnaeDescricao: any(named: 'cnaeDescricao'),
        ),
      );
    });
  });

  group('CnpjCategorizationService (in-memory DB cache round-trip)', () {
    late AppDatabase db;
    late MockCnpjApiService mockApi;
    late CnpjCategorizationService service;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      mockApi = MockCnpjApiService();
      service = CnpjCategorizationService(db.cnpjPreferenceDao, mockApi);
    });

    tearDown(() async {
      await db.close();
    });

    test('second lookup hits local SQLite cache without calling API again',
        () async {
      const cnpj = '11222333000181';
      when(() => mockApi.fetchCnpj(cnpj)).thenAnswer(
        (_) async => const CnpjInfo(
          cnpj: cnpj,
          razaoSocial: 'CLINICA SAUDE LTDA',
          nomeFantasia: 'Clínica Saúde',
          cnaeFiscal: 8630,
          cnaeFiscalDescricao: 'Atividade médica ambulatorial',
        ),
      );

      final first = await service.lookup(cnpj);
      final second = await service.lookup(cnpj);

      expect(first.isValid, isTrue);
      expect(first.suggestedCategory, DeductionCategory.saude);
      expect(first.beneficiario, 'Clínica Saúde');

      expect(second, first);
      verify(() => mockApi.fetchCnpj(cnpj)).called(1);
    });
  });
}
