import 'dart:convert';

import 'package:heimdall_test/src/core/freeze/freeze_store.dart';
import 'package:meta/meta.dart';

/// Matches accepted occurrences and retains only proven baseline improvements.
///
/// Alternatives are matched by position. Within each alternative, diagnostic
/// order is irrelevant, but every current occurrence needs its own saved one.
@internal
final class FreezeMatcher {
  /// Creates a matcher without retaining state between evaluations.
  const FreezeMatcher();

  /// Matches current occurrences and computes the next accepted baseline.
  ({Set<int> accepted, Map<String, FreezeEntry> next}) match(List<FreezeEntry> current, List<FreezeEntry>? known) {
    final accepted = <int>{};
    final next = <String, FreezeEntry>{};

    void retain(FreezeEntry entry) {
      next.update(entry.key, (previous) => previous.withCount(previous.count + entry.count), ifAbsent: () => entry);
    }

    if (known == null) {
      current.forEach(retain);
      return (accepted: accepted, next: next);
    }
    if (current.isEmpty || known.isEmpty) {
      return (accepted: accepted, next: next);
    }

    final identities = <String, _FindingIdentity>{};
    _FindingIdentity identityFor(FreezeEntry entry) => identities.putIfAbsent(entry.key, () => _FindingIdentity(jsonDecode(entry.key) as List));
    final savedGroups = <String, List<({FreezeEntry entry, _FindingIdentity identity})>>{};
    for (final entry in known) {
      final identity = identityFor(entry);
      (savedGroups[identity.header] ??= []).add((entry: entry, identity: identity));
    }
    final currentGroups = <String, List<({int index, _FindingIdentity identity})>>{};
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
        final entry = saved.single.entry;
        final count = entry.count < items.length ? entry.count : items.length;
        for (var index = 0; index < count; index++) {
          accepted.add(items[index].index);
        }
        retain(entry.withCount(count));
        continue;
      }

      final remaining = {for (final item in saved) item.entry.key: item.entry.count};
      final allExact = items.every((item) {
        final key = current[item.index].key;
        final count = remaining[key] ?? 0;
        if (count == 0) {
          return false;
        }
        remaining[key] = count - 1;
        return true;
      });
      final Set<int> matches;
      if (allExact) {
        matches = {for (var index = 0; index < items.length; index++) index};
      } else if (saved.length == 1) {
        // A single saved group has no competing candidates. Compare each unique
        // variation once, then consume the saved occurrence count directly.
        var available = saved.single.entry.count;
        final coverage = <_FindingIdentity, bool>{};
        matches = <int>{};
        for (var index = 0; index < items.length && available > 0; index++) {
          final identity = items[index].identity;
          if (coverage.putIfAbsent(identity, () => saved.single.identity.covers(identity))) {
            matches.add(index);
            available--;
          }
        }
      } else {
        final choices = <_FindingIdentity, List<int>>{};
        matches = _matchOccurrences(
          [
            for (final item in items)
              choices.putIfAbsent(
                item.identity,
                () => [
                  for (var index = 0; index < saved.length; index++)
                    if (saved[index].identity.covers(item.identity)) index,
                ],
              ),
          ],
          [for (final item in saved) item.entry.count],
        );
      }
      accepted.addAll(matches.map((index) => items[index].index));

      // An unaccepted variation of a group does not establish that its previously
      // accepted causes were fixed. Preserve the bucket until it can be matched
      // completely, or disappears. New causes never enter the baseline.
      if (matches.length != items.length && items.first.identity.alternatives.isNotEmpty) {
        for (final item in saved) {
          retain(item.entry);
        }
      } else {
        for (final index in matches) {
          retain(current[items[index].index]);
        }
      }
    }
    return (accepted: accepted, next: next);
  }

  // Maximum bipartite matching with saved occurrence counts as capacities.
  // Reassignment prevents a broad match from consuming the only saved occurrence
  // capable of covering a more restrictive current finding.
  static Set<int> _matchOccurrences(List<List<int>> choices, List<int> capacities) {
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
      final saved = alternatives[index];
      final items = current.alternatives[index];
      if (items.length > saved.length) {
        return false;
      }
      // Ordinary diagnostics need only a multiset comparison. Reserve recursive
      // matching for alternatives containing other composite findings.
      if (saved.every((item) => item.alternatives.isEmpty) && items.every((item) => item.alternatives.isEmpty)) {
        final remaining = <String, int>{};
        for (final item in saved) {
          remaining.update(item.header, (count) => count + 1, ifAbsent: () => 1);
        }
        for (final item in items) {
          final count = remaining[item.header] ?? 0;
          if (count == 0) {
            return false;
          }
          remaining[item.header] = count - 1;
        }
        continue;
      }
      if (FreezeMatcher._matchOccurrences(
            [
              for (final item in items)
                [
                  for (var index = 0; index < saved.length; index++)
                    if (saved[index].covers(item)) index,
                ],
            ],
            List.filled(saved.length, 1),
          ).length !=
          items.length) {
        return false;
      }
    }
    return true;
  }
}
