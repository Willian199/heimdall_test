import 'dart:convert';

import 'package:heimdall_test/src/core/freeze/freeze_store.dart';
import 'package:meta/meta.dart';

typedef _SavedFinding = ({FreezeEntry entry, _FindingIdentity identity});
typedef _CurrentFinding = ({int index, _FindingIdentity identity});

/// Matches accepted occurrences and retains only proven baseline improvements.
///
/// Alternatives are matched by position. Within each alternative, diagnostic
/// order is irrelevant, but every current occurrence needs its own saved one.
@internal
final class FreezeMatcher {
  /// Creates a matcher without retaining state between evaluations.
  const FreezeMatcher();

  /// Matches current occurrences and computes the next accepted baseline.
  ({Set<int> accepted, Map<String, FreezeEntry> next}) match(
    List<FreezeEntry> current,
    List<FreezeEntry>? known,
  ) {
    final accepted = <int>{};
    final next = <String, FreezeEntry>{};

    if (known == null) {
      _retain(next, current);
      return (accepted: accepted, next: next);
    }

    if (current.isEmpty || known.isEmpty) {
      return (accepted: accepted, next: next);
    }

    final identities = <String, _FindingIdentity>{};

    _FindingIdentity identityFor(FreezeEntry entry) => identities.putIfAbsent(
      entry.key,
      () => _FindingIdentity(jsonDecode(entry.key) as List),
    );

    final savedGroups = <String, List<_SavedFinding>>{};
    for (final entry in known) {
      final identity = identityFor(entry);
      (savedGroups[identity.header] ??= []).add((entry: entry, identity: identity));
    }

    final currentGroups = <String, List<_CurrentFinding>>{};
    for (var index = 0; index < current.length; index++) {
      final identity = identityFor(current[index]);
      (currentGroups[identity.header] ??= []).add((index: index, identity: identity));
    }

    for (final group in currentGroups.entries) {
      final saved = savedGroups[group.key];
      if (saved == null) {
        continue;
      }

      final items = group.value;
      // An atomic header is its complete identity. Baselines contain one entry
      // per key, so consuming its count needs neither a graph nor reassignment.
      if (items.first.identity.alternatives.isEmpty) {
        _matchAtomicGroup(items, saved.single.entry, accepted: accepted, next: next);
        continue;
      }

      final matches = _matchCompositeGroup(items, saved, current);
      accepted.addAll(matches.map((index) => items[index].index));

      // An unaccepted variation of a group does not establish that its previously
      // accepted causes were fixed. Preserve the bucket until it can be matched
      // completely, or disappears. New causes never enter the baseline.
      if (matches.length != items.length) {
        _retain(next, saved.map((item) => item.entry));
      } else {
        _retain(next, matches.map((index) => current[items[index].index]));
      }
    }

    return (accepted: accepted, next: next);
  }

  static void _retain(Map<String, FreezeEntry> next, Iterable<FreezeEntry> entries) {
    for (final entry in entries) {
      next.update(
        entry.key,
        (previous) => previous.withCount(previous.count + entry.count),
        ifAbsent: () => entry,
      );
    }
  }

  static void _matchAtomicGroup(
    List<_CurrentFinding> items,
    FreezeEntry saved, {
    required Set<int> accepted,
    required Map<String, FreezeEntry> next,
  }) {
    final count = saved.count < items.length ? saved.count : items.length;
    accepted.addAll(items.take(count).map((item) => item.index));
    _retain(next, [saved.withCount(count)]);
  }

  static Set<int> _matchCompositeGroup(
    List<_CurrentFinding> items,
    List<_SavedFinding> saved,
    List<FreezeEntry> current,
  ) {
    if (_allMatchExactly(items, saved, current)) {
      return {for (var index = 0; index < items.length; index++) index};
    }

    if (saved.length == 1) {
      return _matchSingleSavedGroup(items, saved.single);
    }

    final choices = <_FindingIdentity, List<int>>{};
    final candidates = [
      for (final item in items)
        choices.putIfAbsent(
          item.identity,
          () => [
            for (var index = 0; index < saved.length; index++)
              if (saved[index].identity.covers(item.identity)) index,
          ],
        ),
    ];
    return _matchOccurrences(candidates, [for (final item in saved) item.entry.count]);
  }

  static bool _allMatchExactly(
    List<_CurrentFinding> items,
    List<_SavedFinding> saved,
    List<FreezeEntry> current,
  ) {
    final remaining = {for (final item in saved) item.entry.key: item.entry.count};
    for (final item in items) {
      final key = current[item.index].key;
      final count = remaining[key] ?? 0;
      if (count == 0) {
        return false;
      }

      remaining[key] = count - 1;
    }

    return true;
  }

  // A single saved group has no competing candidates. Compare each unique
  // variation once, then consume the saved occurrence count directly.
  static Set<int> _matchSingleSavedGroup(List<_CurrentFinding> items, _SavedFinding saved) {
    var available = saved.entry.count;
    final coverage = <_FindingIdentity, bool>{};
    final matches = <int>{};
    for (var index = 0; index < items.length && available > 0; index++) {
      final identity = items[index].identity;
      if (coverage.putIfAbsent(identity, () => saved.identity.covers(identity))) {
        matches.add(index);
        available--;
      }
    }

    return matches;
  }
}

// Maximum bipartite matching with saved occurrence counts as capacities.
// Reassignment prevents a broad match from consuming the only saved occurrence
// capable of covering a more restrictive current finding.
Set<int> _matchOccurrences(List<List<int>> choices, List<int> capacities) {
  final assigned = [for (final _ in capacities) <int>[]];
  final visited = List.filled(capacities.length, -1);

  bool assign(int current, int attempt) {
    for (final saved in choices[current]) {
      if (visited[saved] == attempt) {
        continue;
      }

      visited[saved] = attempt;
      final slots = assigned[saved];
      if (slots.length < capacities[saved]) {
        slots.add(current);
        return true;
      }

      for (var index = 0; index < slots.length; index++) {
        if (assign(slots[index], attempt)) {
          slots[index] = current;
          return true;
        }
      }
    }

    return false;
  }

  for (var index = 0; index < choices.length; index++) {
    assign(index, index);
  }

  return assigned.expand((slots) => slots).toSet();
}

/// Source identity plus the recursively decoded causes of a composite finding.
final class _FindingIdentity {
  _FindingIdentity(List<dynamic> value)
    : header = jsonEncode([value.take(6).toList(), value.length == 7]),
      alternatives = value.length == 6
          ? const []
          : [
              for (final alternative in value[6] as List) [for (final child in alternative as List) _FindingIdentity(child as List)],
            ];

  final String header;
  final List<List<_FindingIdentity>> alternatives;

  bool covers(_FindingIdentity current) {
    if (header != current.header || alternatives.length != current.alternatives.length) {
      return false;
    }

    for (var index = 0; index < alternatives.length; index++) {
      if (!_coversAlternative(alternatives[index], current.alternatives[index])) {
        return false;
      }
    }

    return true;
  }

  static bool _coversAlternative(List<_FindingIdentity> saved, List<_FindingIdentity> current) {
    if (current.length > saved.length) {
      return false;
    }

    // Ordinary diagnostics need only a multiset comparison. Reserve recursive
    // matching for alternatives containing other composite findings.
    if (saved.every((item) => item.alternatives.isEmpty) && current.every((item) => item.alternatives.isEmpty)) {
      return _coversAtomicCauses(saved, current);
    }

    final candidates = [
      for (final item in current)
        [
          for (var index = 0; index < saved.length; index++)
            if (saved[index].covers(item)) index,
        ],
    ];
    return _matchOccurrences(candidates, List.filled(saved.length, 1)).length == current.length;
  }

  static bool _coversAtomicCauses(List<_FindingIdentity> saved, List<_FindingIdentity> current) {
    final remaining = <String, int>{};
    for (final item in saved) {
      remaining.update(item.header, (count) => count + 1, ifAbsent: () => 1);
    }

    for (final item in current) {
      final count = remaining[item.header] ?? 0;
      if (count == 0) {
        return false;
      }

      remaining[item.header] = count - 1;
    }

    return true;
  }
}
