/// Builds a safe publisher favicon URL for the article image fallback.
/// Only HTTPS publisher URLs are accepted.
String? publisherFaviconUrl(String articleUrl) {
  final uri = Uri.tryParse(articleUrl.trim());
  if (uri == null ||
      !uri.hasAuthority ||
      uri.scheme.toLowerCase() != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return Uri.https('www.google.com', '/s2/favicons', {
    'domain': uri.host,
    'sz': '128',
  }).toString();
}

/// Resolves a feed image URL against its publisher URL.
/// Returns null for malformed, credential-bearing, or non-HTTPS URLs.
String? resolveArticleMediaUrl(String? rawUrl, String articleUrl) {
  final raw = rawUrl?.trim() ?? '';
  if (raw.isEmpty) return null;
  final base = Uri.tryParse(articleUrl.trim());
  final parsed = Uri.tryParse(raw);
  if (base == null || parsed == null || !base.hasAuthority) return null;
  final resolved = parsed.hasScheme ? parsed : base.resolveUri(parsed);
  if (!resolved.hasAuthority ||
      resolved.scheme.toLowerCase() != 'https' ||
      resolved.host.isEmpty ||
      resolved.userInfo.isNotEmpty) {
    return null;
  }
  return resolved.toString();
}
