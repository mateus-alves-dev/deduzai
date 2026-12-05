import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps each share target separate, even for exports in the same second.
Future<File> writeTemporaryExport(String name, List<int> bytes) async {
  final directory = await getTemporaryDirectory();
  final exportDirectory = await directory.createTemp('deduzai_export_');
  return File(p.join(exportDirectory.path, name)).writeAsBytes(bytes);
}
