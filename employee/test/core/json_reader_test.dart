import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/json/json_reader.dart';
import 'package:kapson_hrms/core/models/common_models.dart';

void main() {
  test('missing, null and wrong-typed fields fall back to defaults', () {
    final json = JsonReader({'name': null, 'count': 'oops', 'items': 'not a list', 'nested': 5});

    expect(json.string('name', 'fallback'), 'fallback');
    expect(json.string('absent'), '');
    expect(json.integer('count', 7), 7);
    expect(json.list('items'), isEmpty);
    expect(json.objects('items'), isEmpty);
    expect(json.object('nested').isEmpty, isTrue);
    expect(json.dateTime('absent'), isNull);
    expect(json.boolean('absent'), isFalse);
  });

  test('a non-map source reads as empty', () {
    expect(JsonReader(null).string('x', 'd'), 'd');
    expect(JsonReader([1, 2]).integer('x'), 0);
  });

  test('numbers arrive as ints, doubles or strings', () {
    final json = JsonReader({'a': 3, 'b': 2.6, 'c': '4.5', 'd': true});
    expect(json.integer('a'), 3);
    expect(json.integer('b'), 3);
    expect(json.number('c'), 4.5);
    expect(json.string('d'), 'true');
  });

  test('falls back to PascalCase keys', () {
    expect(JsonReader({'DisplayName': 'Asha'}).string('displayName'), 'Asha');
  });

  test('parses .NET TimeSpan, TimeOnly and DateOnly', () {
    final json = JsonReader({'worked': '1.02:30:00', 'checkIn': '09:15:00', 'date': '2026-11-03'});
    expect(json.duration('worked'), const Duration(days: 1, hours: 2, minutes: 30));
    expect(json.timeOfDay('checkIn'), const Duration(hours: 9, minutes: 15));
    expect(json.date('date'), DateTime(2026, 11, 3));
  });

  test('extra and missing fields do not break a model', () {
    final kpi = Kpi.fromJson(JsonReader({'key': 'present', 'unexpected': {'deep': true}}));
    expect(kpi.key, 'present');
    expect(kpi.title, '');
    expect(kpi.value, '—');
    expect(kpi.isAvailable, isTrue);
  });
}
