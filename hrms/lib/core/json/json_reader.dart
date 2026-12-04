/// Reads API JSON without trusting its shape.
///
/// Every accessor returns a sensible default for a missing key, a `null`, or a value of the
/// wrong type, so a server that adds, drops or renames a field degrades a screen instead of
/// crashing it. Keys are looked up as given, then with the first letter upper-cased
/// (`displayName` / `DisplayName`).
class JsonReader {
  JsonReader(Object? source) : _map = source is Map ? source : const {};

  final Map<dynamic, dynamic> _map;

  /// The underlying map, for debugging and tests.
  Map<dynamic, dynamic> get raw => _map;

  bool get isEmpty => _map.isEmpty;

  bool has(String key) => _value(key) != null;

  Object? _value(String key) {
    if (_map.containsKey(key)) return _map[key];
    if (key.isEmpty) return null;
    final pascal = key[0].toUpperCase() + key.substring(1);
    return _map[pascal];
  }

  String string(String key, [String fallback = '']) => stringOrNull(key) ?? fallback;

  String? stringOrNull(String key) {
    final value = _value(key);
    if (value == null) return null;
    if (value is String) return value;
    if (value is num || value is bool) return value.toString();
    return null;
  }

  int integer(String key, [int fallback = 0]) => integerOrNull(key) ?? fallback;

  int? integerOrNull(String key) {
    final value = _value(key);
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.round();
    return null;
  }

  double number(String key, [double fallback = 0]) => numberOrNull(key) ?? fallback;

  double? numberOrNull(String key) {
    final value = _value(key);
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  bool boolean(String key, [bool fallback = false]) {
    final value = _value(key);
    if (value is bool) return value;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true') return true;
      if (lower == 'false') return false;
    }
    if (value is num) return value != 0;
    return fallback;
  }

  /// A timestamp, converted to local time. `null` when missing or unparseable.
  DateTime? dateTime(String key) {
    final value = stringOrNull(key);
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  /// A calendar date (`yyyy-MM-dd`), as a local midnight with no time-zone shift.
  DateTime? date(String key) {
    final value = stringOrNull(key);
    if (value == null || value.length < 10) return null;
    final parsed = DateTime.tryParse(value.substring(0, 10));
    return parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// A .NET `TimeSpan` (`hh:mm:ss`, `d.hh:mm:ss`) or a number of seconds.
  Duration duration(String key) {
    final value = _value(key);
    if (value is num) return Duration(seconds: value.round());
    if (value is! String) return Duration.zero;
    return parseTimeSpan(value) ?? Duration.zero;
  }

  /// A .NET `TimeOnly` (`HH:mm[:ss]`), as minutes since midnight.
  Duration? timeOfDay(String key) {
    final value = stringOrNull(key);
    return value == null ? null : parseTimeSpan(value);
  }

  JsonReader object(String key) => JsonReader(_value(key));

  /// `null` when the key is missing or not an object.
  JsonReader? objectOrNull(String key) {
    final value = _value(key);
    return value is Map ? JsonReader(value) : null;
  }

  List<Object?> list(String key) {
    final value = _value(key);
    return value is List ? value : const [];
  }

  List<JsonReader> objects(String key) =>
      list(key).whereType<Map<dynamic, dynamic>>().map(JsonReader.new).toList();

  List<String> strings(String key) => list(key).whereType<String>().toList();

  /// A `{string: int}` map, such as pipeline counts.
  Map<String, int> intMap(String key) {
    final value = _value(key);
    if (value is! Map) return const {};
    return {
      for (final entry in value.entries)
        if (entry.value is num) entry.key.toString(): (entry.value as num).round(),
    };
  }

  static Duration? parseTimeSpan(String value) {
    final match = RegExp(r'^(-)?(?:(\d+)\.)?(\d{1,2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final duration = Duration(
      days: int.tryParse(match.group(2) ?? '') ?? 0,
      hours: int.parse(match.group(3)!),
      minutes: int.parse(match.group(4)!),
      seconds: int.tryParse(match.group(5) ?? '') ?? 0,
    );
    return match.group(1) == null ? duration : -duration;
  }
}
