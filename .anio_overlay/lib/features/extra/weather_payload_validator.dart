bool _isValidIsoTimestamp(Object? value) {
  if (value is! String || DateTime.tryParse(value) == null) return false;
  final match = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})').firstMatch(value);
  if (match == null) return false;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}

/// Validates the parallel arrays returned by the Open-Meteo forecast API
/// before the UI indexes them. A malformed/partial response is shown as an
/// error state instead of crashing the weather screen.
bool isValidOpenMeteoPayload(Object? value) {
  if (value is! Map) return false;
  final current = value['current'];
  final hourly = value['hourly'];
  final daily = value['daily'];
  if (current is! Map || hourly is! Map || daily is! Map) return false;

  const currentFields = [
    'temperature_2m',
    'apparent_temperature',
    'relative_humidity_2m',
    'wind_speed_10m',
    'precipitation',
  ];
  if (!currentFields.every((field) => current[field] is num)) return false;

  bool hasParallelLists(Map section, List<String> fields,
      {required int minimumTimeLength}) {
    final values = fields.map((field) => section[field]).toList();
    if (values.any((entry) => entry is! List)) return false;
    final lists = values.cast<List>();
    final length = lists.first.length;
    if (length == 0 || lists.any((list) => list.length != length)) {
      return false;
    }
    final times = lists.first;
    if (times.any((time) =>
        time is! String ||
        time.length < minimumTimeLength ||
        !_isValidIsoTimestamp(time))) {
      return false;
    }
    return lists.skip(1).every((list) => list.every((item) => item is num));
  }

  return hasParallelLists(
        hourly,
        ['time', 'temperature_2m', 'precipitation_probability'],
        minimumTimeLength: 16,
      ) &&
      hasParallelLists(
        daily,
        [
          'time',
          'temperature_2m_min',
          'temperature_2m_max',
          'precipitation_probability_max',
        ],
        minimumTimeLength: 10,
      );
}
