import 'package:equatable/equatable.dart';

/// One server search result (`SearchResultItemDto`).
class SearchHit extends Equatable {
  const SearchHit({required this.type, required this.id, required this.title, this.subtitle});

  /// `employee`, `job` or `applicant`.
  final String type;
  final String id;
  final String title;
  final String? subtitle;

  @override
  List<Object?> get props => [type, id, title, subtitle];
}

/// One group of server results, with the total before paging.
class SearchGroup extends Equatable {
  const SearchGroup({required this.scope, required this.hits, required this.total});

  /// `employees`, `jobs` or `applicants`.
  final String scope;
  final List<SearchHit> hits;
  final int total;

  String get title => switch (scope) {
        'employees' => 'People',
        'jobs' => 'Job openings',
        'applicants' => 'Applicants',
        _ => scope.isEmpty ? 'Results' : scope[0].toUpperCase() + scope.substring(1),
      };

  @override
  List<Object?> get props => [scope, hits, total];
}

/// A screen of the app that search can open: matched on its title, subtitle and keywords.
class ScreenEntry {
  const ScreenEntry({
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.keywords = const [],
  });

  final String emoji;
  final String title;
  final String subtitle;
  final List<String> keywords;

  /// Every word of [query] must appear somewhere in the title, subtitle or keywords.
  bool matches(String query) {
    final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return false;
    final haystack = [title, subtitle, ...keywords].join(' ').toLowerCase();
    return words.every(haystack.contains);
  }

  /// Title matches sort before subtitle/keyword matches.
  int rank(String query) => title.toLowerCase().contains(query.trim().toLowerCase()) ? 0 : 1;
}

abstract interface class SearchRepository {
  /// `GET search?query=&pageSize=` — people, job openings and applicants the caller may see.
  Future<List<SearchGroup>> search(String query);
}
