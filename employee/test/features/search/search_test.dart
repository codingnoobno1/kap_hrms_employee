import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/json/json_reader.dart';
import 'package:kapson_hrms/features/search/data/search_repository_impl.dart';
import 'package:kapson_hrms/features/search/domain/search_models.dart';

void main() {
  group('ScreenEntry', () {
    const gatePass = ScreenEntry(
      emoji: '📝',
      title: 'Apply Gate Pass',
      subtitle: 'Request early exit/entry pass',
      keywords: ['exit'],
    );

    test('matches every word, in any order and case', () {
      expect(gatePass.matches('gate'), isTrue);
      expect(gatePass.matches('PASS apply'), isTrue);
      expect(gatePass.matches('early exit'), isTrue);
      expect(gatePass.matches('gate salary'), isFalse);
      expect(gatePass.matches('   '), isFalse);
    });

    test('ranks title matches first', () {
      expect(gatePass.rank('gate'), 0);
      expect(gatePass.rank('early'), 1);
    });
  });

  group('SearchRepositoryImpl.parseGroups', () {
    test('reads groups in a fixed order with totals', () {
      final groups = SearchRepositoryImpl.parseGroups(JsonReader({
        'groups': {
          'applicants': [
            {'type': 'applicant', 'id': 'a1', 'title': 'Ravi Kumar', 'subtitle': 'Store Manager'},
          ],
          'employees': [
            {'type': 'employee', 'id': 'e1', 'title': 'John Doe', 'subtitle': 'Cashier'},
            {'type': 'employee', 'id': 'e2', 'title': ''},
          ],
        },
        'facets': {'employees': 42, 'applicants': 1},
      }));

      expect(groups.map((g) => g.scope), ['employees', 'applicants']);
      expect(groups.first.hits.single.title, 'John Doe');
      expect(groups.first.total, 42);
      expect(groups.first.title, 'People');
    });

    test('empty or odd payloads give no groups', () {
      expect(SearchRepositoryImpl.parseGroups(JsonReader(null)), isEmpty);
      expect(SearchRepositoryImpl.parseGroups(JsonReader({'groups': {'jobs': 'x'}})), isEmpty);
    });
  });
}
