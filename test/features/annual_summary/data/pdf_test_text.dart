import 'dart:convert';
import 'dart:io';

/// Reads text runs from reports generated with the app's Inter fonts.
List<String> readPdfText(List<int> bytes) {
  final objects = {
    for (final match in RegExp(r'(\d+) 0 obj\n([\s\S]*?)\nendobj').allMatches(
      latin1.decode(bytes),
    ))
      match[1]!: match[2]!,
  };
  final fontMaps = <String, Map<int, int>>{};
  for (final object in objects.entries) {
    final cmap = RegExp(r'/ToUnicode\s+(\d+) 0 R').firstMatch(object.value);
    if (cmap == null) continue;
    final unicode = _readStream(objects[cmap[1]]!);
    fontMaps[object.key] = {
      for (final match in RegExp(
        '<([0-9A-F]+)> <([0-9A-F]+)>',
      ).allMatches(unicode.split('beginbfchar').last))
        int.parse(match[1]!, radix: 16): int.parse(match[2]!, radix: 16),
    };
  }

  final text = <String>[];
  final pageContents = RegExp(r'/Contents\s*(\[[^\]]+\]|\d+ 0 R)');
  final contentRef = RegExp(r'(\d+) 0 R');
  final textRun = RegExp(r'/F(\d+)\s+[\d.]+ Tf [^\[]*\[<([a-f0-9]+)>\]TJ');
  final glyph = RegExp('[a-f0-9]{4}');
  for (final page in objects.values) {
    final contents = pageContents.firstMatch(page);
    if (contents == null) continue;
    for (final ref in contentRef.allMatches(contents[1]!)) {
      for (final match in textRun.allMatches(_readStream(objects[ref[1]]!))) {
        final characters = fontMaps[match[1]]!;
        text.add(
          String.fromCharCodes([
            for (final char in glyph.allMatches(match[2]!))
              characters[int.parse(char[0]!, radix: 16)]!,
          ]),
        );
      }
    }
  }
  return text;
}

String _readStream(String object) {
  final stream = object.indexOf('stream\n');
  final header = object.substring(0, stream);
  final length = int.parse(RegExp(r'/Length\s+(\d+)').firstMatch(header)![1]!);
  final start = stream + 'stream\n'.length;
  final content = object.substring(start, start + length);
  if (!header.contains('/FlateDecode')) return content;
  return latin1.decode(zlib.decode(latin1.encode(content)));
}
