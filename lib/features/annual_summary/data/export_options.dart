/// Options for a single export, held in memory for the duration of the request.
class ExportOptions {
  const ExportOptions({
    this.includeReceiptAppendix = false,
    this.taxpayerName,
    this.taxpayerCpf,
  });

  final bool includeReceiptAppendix;
  final String? taxpayerName;
  final String? taxpayerCpf;
}
