import 'package:flutter_test/flutter_test.dart';
import '../lib/features/extra/feed_url_validator.dart';

void main() {
  group('parseFeedUri', () {
    test('accepts HTTP and HTTPS feed URLs', () {
      expect(parseFeedUri('https://example.com/feed.xml')?.host, 'example.com');
      expect(parseFeedUri('http://example.com/rss')?.scheme, 'http');
    });

    test('rejects unsupported schemes and missing hosts', () {
      expect(parseFeedUri('javascript://example.com/feed'), isNull);
      expect(parseFeedUri('file:///tmp/feed.xml'), isNull);
      expect(parseFeedUri('https:///feed.xml'), isNull);
      expect(parseFeedUri('not a url'), isNull);
    });

    test('rejects embedded credentials in feed URLs', () {
      expect(parseFeedUri('https://user:password@example.com/feed'), isNull);
    });

    test('trims surrounding whitespace', () {
      expect(parseFeedUri('  https://example.com/rss  ')?.toString(),
          'https://example.com/rss');
    });
  });
}
