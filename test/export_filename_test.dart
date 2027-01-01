import 'package:flutter_test/flutter_test.dart';
import 'package:postermint/features/export/export_service.dart';

void main() {
  group('buildBrandedDownloadFilename', () {
    test('appends GO Poster to user design title', () {
      expect(
        buildBrandedDownloadFilename(rawTitle: 'Shop A', extension: 'png'),
        'Shop A GO Poster.png',
      );
      expect(
        buildBrandedDownloadFilename(rawTitle: 'Shop B Menu', extension: 'PDF'),
        'Shop B Menu GO Poster.pdf',
      );
    });

    test('strips traversal, illegal chars, and avoids duplicate suffix', () {
      expect(
        buildBrandedDownloadFilename(
          rawTitle: '../Shop:A/Menu*?',
          extension: 'png',
        ),
        'Shop A Menu GO Poster.png',
      );
      expect(
        buildBrandedDownloadFilename(rawTitle: '   ..///   ', extension: 'pdf'),
        'Design GO Poster.pdf',
      );
      expect(
        buildBrandedDownloadFilename(
          rawTitle: 'Burger Card GO Poster',
          extension: 'png',
        ),
        'Burger Card GO Poster.png',
      );
    });

    test('rejects non-png/pdf extensions', () {
      expect(
        () => buildBrandedDownloadFilename(rawTitle: 'Shop', extension: 'svg'),
        throwsArgumentError,
      );
      expect(
        () => buildBrandedDownloadFilename(rawTitle: 'Shop', extension: 'exe'),
        throwsArgumentError,
      );
    });
  });
}
