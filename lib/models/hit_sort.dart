import 'package:collection/collection.dart';
import 'package:path/path.dart' as p;

import 'search_hit.dart';

enum HitSortField {
  name('Name', defaultAscending: true),
  matches('Matches', defaultAscending: false),
  type('File type', defaultAscending: true),
  modified('Date modified', defaultAscending: false),
  size('Size', defaultAscending: false);

  const HitSortField(this.label, {required this.defaultAscending});

  final String label;
  final bool defaultAscending;
}

class HitSort {
  const HitSort({this.field = HitSortField.name, this.ascending = true});

  final HitSortField field;
  final bool ascending;

  /// Returns a sorted copy. Ties are always broken by name, then path.
  List<SearchHit> apply(List<SearchHit> hits) {
    final names = {for (final h in hits) h.path: p.basename(h.path)};

    int byName(SearchHit a, SearchHit b) =>
        // Natural order, so "Chapter 36" comes before "Chapter 291".
        compareAsciiLowerCaseNatural(names[a.path]!, names[b.path]!);

    int byField(SearchHit a, SearchHit b) => switch (field) {
          HitSortField.name => byName(a, b),
          HitSortField.matches => a.matchCount.compareTo(b.matchCount),
          HitSortField.type => a.extension.compareTo(b.extension),
          HitSortField.modified => a.modifiedMs.compareTo(b.modifiedMs),
          HitSortField.size => a.sizeBytes.compareTo(b.sizeBytes),
        };

    return [...hits]..sort((a, b) {
        final primary = ascending ? byField(a, b) : byField(b, a);
        if (primary != 0) return primary;
        final name = byName(a, b);
        return name != 0 ? name : a.path.compareTo(b.path);
      });
  }
}
