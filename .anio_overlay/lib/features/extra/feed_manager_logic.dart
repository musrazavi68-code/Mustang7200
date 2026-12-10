import 'feed_url_validator.dart';

class FeedImportRow {
  const FeedImportRow({required this.lineNumber, required this.title, required this.url, required this.category, required this.error});
  final int lineNumber;
  final String title;
  final Uri url;
  final String category;
  final String? error;
  bool get isValid => error == null;
}

/// Parses one feed per line: title | HTTPS URL | category.
List<FeedImportRow> parseFeedImportText(String raw, Iterable<String> existingUrls) {
  final seen = <String>{};
  for (final value in existingUrls) {
    final parsed = parseFeedUri(value);
    if (parsed != null) seen.add(parsed.toString());
  }
  final result = <FeedImportRow>[];
  final lines = raw.split(RegExp(r'\r?\n'));
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final parts = line.split('|').map((part) => part.trim()).toList();
    final title = parts.isNotEmpty ? parts.first : '';
    final rawUrl = parts.length > 1 ? parts[1] : '';
    final category = parts.length > 2 && parts[2].isNotEmpty ? parts[2] : 'عمومی';
    final uri = parseFeedUri(rawUrl);
    String? error;
    if (parts.length < 2 || parts.length > 3 || title.isEmpty) {
      error = 'قالب ردیف نامعتبر است';
    } else if (uri == null) {
      error = 'نشانی HTTPS معتبر نیست';
    } else if (!seen.add(uri.toString())) {
      error = 'نشانی تکراری است';
    }
    result.add(FeedImportRow(
      lineNumber: index + 1,
      title: title,
      url: uri ?? Uri.parse('https://invalid.invalid/'),
      category: category,
      error: error,
    ));
  }
  return result;
}
