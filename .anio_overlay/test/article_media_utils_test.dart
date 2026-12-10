import 'package:flutter_test/flutter_test.dart';
import '../lib/features/news/article_media_utils.dart';

void main() {
  group('article media URL safety', () {
    test('creates HTTPS publisher favicon fallback', () {
      expect(
        publisherFaviconUrl('https://news.example.com/story/1'),
        'https://www.google.com/s2/favicons?domain=news.example.com&sz=128',
      );
    });

    test('rejects malformed, insecure and credential-bearing publishers', () {
      expect(publisherFaviconUrl('http://news.example.com/story'), isNull);
      expect(publisherFaviconUrl('not a url'), isNull);
      expect(publisherFaviconUrl('https://user:pass@news.example.com'), isNull);
    });

    test('resolves relative HTTPS media URLs', () {
      expect(
        resolveArticleMediaUrl('/images/story.jpg', 'https://news.example.com/story/1'),
        'https://news.example.com/images/story.jpg',
      );
    });

    test('rejects empty, HTTP, malformed and credential-bearing media URLs', () {
      expect(resolveArticleMediaUrl(null, 'https://news.example.com'), isNull);
      expect(resolveArticleMediaUrl('http://cdn.example.com/a.jpg', 'https://news.example.com'), isNull);
      expect(resolveArticleMediaUrl('https://u:p@cdn.example.com/a.jpg', 'https://news.example.com'), isNull);
      expect(resolveArticleMediaUrl('::::', 'https://news.example.com'), isNull);
    });
  });
}
