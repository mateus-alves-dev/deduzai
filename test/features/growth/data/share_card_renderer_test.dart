import 'dart:io';

import 'package:deduzai/features/growth/data/share_card_renderer.dart';
import 'package:deduzai/features/growth/domain/models/share_card_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShareCardRenderer', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('share_card_renderer_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'captures RepaintBoundary to deterministic non-empty PNG file',
      (tester) async {
        final boundaryKey = GlobalKey();
        final renderer = ShareCardRenderer(
          tempDirectoryProvider: () async => tempDir,
          pixelRatio: 2,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: const SizedBox(
                  width: 120,
                  height: 120,
                  child: ColoredBox(color: Colors.teal),
                ),
              ),
            ),
          ),
        );

        late File outputFile;
        await tester.runAsync(() async {
          outputFile = await renderer.renderBoundaryToPng(
            boundaryKey: boundaryKey,
            fiscalYear: 2026,
            format: ShareCardFormat.square,
          );
        });

        expect(outputFile.existsSync(), isTrue);
        expect(
          outputFile.path.endsWith('deduzai_share_ir_2026_square.png'),
          isTrue,
        );

        final bytes = outputFile.readAsBytesSync();
        expect(bytes.length, greaterThan(8));
        // PNG magic signature: 89 50 4E 47
        expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);

        // Re-rendering same year + format overwrites deterministically.
        late File secondFile;
        await tester.runAsync(() async {
          secondFile = await renderer.renderBoundaryToPng(
            boundaryKey: boundaryKey,
            fiscalYear: 2026,
            format: ShareCardFormat.square,
          );
        });
        expect(secondFile.path, outputFile.path);
      },
    );

    test(
      'throws ShareCardRenderException when boundary is unattached',
      () async {
      final unattachedKey = GlobalKey();
      final renderer = ShareCardRenderer(
        tempDirectoryProvider: () async => tempDir,
      );

      await expectLater(
        () => renderer.renderBoundaryToPng(
          boundaryKey: unattachedKey,
          fiscalYear: 2026,
          format: ShareCardFormat.stories,
        ),
        throwsA(isA<ShareCardRenderException>()),
      );
    });
  });
}
