/// Shared category/source mapping for ANIO discovery portals.
bool matchesAnioPortal({
  required String kind,
  required String category,
  required String sourceId,
}) {
  final normalizedKind = kind.trim().toLowerCase();
  final normalizedCategory = category.trim().toLowerCase();
  final normalizedId = sourceId.trim().toLowerCase();
  bool hasAny(String value, List<String> tokens) =>
      tokens.any(value.contains);

  switch (normalizedKind) {
    case 'art':
      return hasAny(normalizedCategory, const ['هنر', 'فرهنگ']) ||
          hasAny(normalizedId, const [
            'roozrang', 'artymag', 'irancartoon', 'farsshowcase',
          ]);
    case 'jobs':
      return hasAny(normalizedCategory, const ['استخدام', 'شغل', 'کاریابی']) ||
          hasAny(normalizedId, const ['iranestekhdam', 'job', 'career']);
    case 'video':
      return hasAny(normalizedCategory, const ['فناوری', 'تکنولوژی', 'آموزشی', 'ویدئو']) ||
          hasAny(normalizedId, const [
            'zoomit', 'zoomg', 'zoomtech', 'farnet', 'gadget', 'ted', 'video',
          ]);
    default:
      return false;
  }
}
