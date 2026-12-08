import 'package:deduzai/core/database/daos/accountant_link_dao.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';

/// Refreshes IRPF fiscal-year parameters from `config/fiscalYears/{year}` only
/// when an accountant link is active, falling back silently to bundled V1
/// parameters whenever unlinked, offline, or receiving invalid data.
class CloudFiscalYearConfigService {
  const CloudFiscalYearConfigService(this._linkDao, this._cloudGateway);

  final AccountantLinkDao _linkDao;
  final SyncCloudGateway _cloudGateway;

  /// Fetches and caches [year] parameters when linked, or returns `null`.
  Future<FiscalYearTaxConfig?> refreshIfLinked(int year) async {
    if (!await _linkDao.isLinked()) {
      return null;
    }

    try {
      final remote = await _cloudGateway.fetchFiscalYearConfig(year);
      if (remote == null ||
          remote.brackets.isEmpty ||
          remote.educationCapInCents < 0 ||
          remote.dependentDeductionInCents < 0 ||
          remote.simplifiedDiscountRatePercent < 0 ||
          remote.simplifiedDiscountCapInCents < 0 ||
          remote.pgblRatePercent < 0) {
        return null;
      }

      final config = remote.toFiscalYearTaxConfig();
      FiscalYearTaxConfig.upsertCloudOverride(config);
      return config;
    } on Object {
      return null;
    }
  }
}
