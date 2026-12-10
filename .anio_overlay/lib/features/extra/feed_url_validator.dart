/// Validates user-supplied RSS/Atom feed URLs before they are persisted.
Uri? parseFeedUri(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      !const {'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}
