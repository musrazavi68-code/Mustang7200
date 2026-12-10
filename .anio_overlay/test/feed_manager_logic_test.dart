import 'package:flutter_test/flutter_test.dart';
import '../lib/features/extra/feed_manager_logic.dart';

void main() {
  group('parseFeedImportText', () {
    test('parses valid rows and defaults an omitted category', () {
      final rows = parseFeedImportText(
        'خبرگزاری الف | https://a.example/rss | فناوری\nخبرگزاری ب | https://b.example/feed',
        const [],
      );
      expect(rows, hasLength(2));
      expect(rows.every((row) => row.isValid), isTrue);
      expect(rows.first.category, 'فناوری');
      expect(rows.last.category, 'عمومی');
    });

    test('rejects insecure, malformed and credential-bearing URLs', () {
      final rows = parseFeedImportText(
        'ناامن | http://bad.example/rss\nبدون میزبان | https:///rss\nورود | https://u:p@example.com/rss',
        const [],
      );
      expect(rows, hasLength(3));
      expect(rows.every((row) => !row.isValid), isTrue);
    });

    test('rejects duplicates against existing sources and within a batch', () {
      final rows = parseFeedImportText(
        'موجود | https://same.example/rss\nجدید | https://new.example/rss\nتکراری | https://new.example/rss',
        const ['https://same.example/rss'],
      );
      expect(rows[0].error, 'نشانی تکراری است');
      expect(rows[1].isValid, isTrue);
      expect(rows[2].error, 'نشانی تکراری است');
    });

    test('ignores blank lines and comments but reports malformed data rows', () {
      final rows = parseFeedImportText(
        '\n# feeds\nاین ردیف جداکننده ندارد\nنام | https://valid.example/rss | خبر',
        const [],
      );
      expect(rows, hasLength(2));
      expect(rows.first.lineNumber, 3);
      expect(rows.first.isValid, isFalse);
      expect(rows.last.lineNumber, 4);
      expect(rows.last.isValid, isTrue);
    });
  });
}
