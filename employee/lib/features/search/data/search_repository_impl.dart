import '../../../core/json/json_reader.dart';
import '../../../core/network/api_client.dart';
import '../domain/search_models.dart';

class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._api);

  static const _order = ['employees', 'jobs', 'applicants'];

  final ApiClient _api;

  @override
  Future<List<SearchGroup>> search(String query) async {
    final json = await _api.getObject('api/mobile/v1/search', query: {'query': query, 'pageSize': 10});
    return parseGroups(json);
  }

  /// Reads `{groups: {scope: [item]}, facets: {scope: total}}` into groups in a fixed order.
  static List<SearchGroup> parseGroups(JsonReader json) {
    final groups = json.object('groups').raw;
    final facets = json.intMap('facets');
    final result = <SearchGroup>[];
    for (final entry in groups.entries) {
      final scope = entry.key.toString();
      final items = entry.value is List ? entry.value as List : const [];
      final hits = [
        for (final item in items.whereType<Map<dynamic, dynamic>>().map(JsonReader.new))
          if (item.string('title').isNotEmpty)
            SearchHit(
              type: item.string('type'),
              id: item.string('id'),
              title: item.string('title'),
              subtitle: item.stringOrNull('subtitle'),
            ),
      ];
      if (hits.isEmpty) continue;
      // facets are keyed like groups; the server may send either casing.
      final total = facets[scope] ?? facets.entries.where((f) => f.key.toLowerCase() == scope.toLowerCase()).firstOrNull?.value;
      result.add(SearchGroup(scope: scope.toLowerCase(), hits: hits, total: total ?? hits.length));
    }
    int position(SearchGroup g) {
      final i = _order.indexOf(g.scope);
      return i < 0 ? _order.length : i;
    }

    result.sort((a, b) => position(a).compareTo(position(b)));
    return result;
  }
}
