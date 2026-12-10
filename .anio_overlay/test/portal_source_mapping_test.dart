import 'package:flutter_test/flutter_test.dart';
import '../lib/features/extra/portal_source_mapping.dart';

void main() {
  group('ANIO discovery portal source mapping', () {
    test('maps art and culture sources by category or provider id', () {
      expect(matchesAnioPortal(kind: 'art', category: 'فرهنگ و هنر', sourceId: 'custom-1'), isTrue);
      expect(matchesAnioPortal(kind: 'art', category: 'عمومی', sourceId: 'roozrang'), isTrue);
      expect(matchesAnioPortal(kind: 'art', category: 'عمومی', sourceId: 'unrelated'), isFalse);
    });

    test('maps employment sources', () {
      expect(matchesAnioPortal(kind: 'jobs', category: 'استخدام', sourceId: 'custom'), isTrue);
      expect(matchesAnioPortal(kind: 'jobs', category: 'عمومی', sourceId: 'iranestekhdam'), isTrue);
      expect(matchesAnioPortal(kind: 'jobs', category: 'عمومی', sourceId: 'unknown'), isFalse);
    });

    test('maps technology, education and video sources', () {
      expect(matchesAnioPortal(kind: 'video', category: 'فناوری', sourceId: 'custom'), isTrue);
      expect(matchesAnioPortal(kind: 'video', category: 'عمومی', sourceId: 'zoomit'), isTrue);
      expect(matchesAnioPortal(kind: 'video', category: 'عمومی', sourceId: 'unknown'), isFalse);
    });

    test('unknown portal kinds never match', () {
      expect(matchesAnioPortal(kind: 'other', category: 'فناوری', sourceId: 'zoomit'), isFalse);
    });
  });
}
