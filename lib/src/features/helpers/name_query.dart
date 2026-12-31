import 'package:heimdall_test/heimdall_test.dart';

/// Matches a list of names in one traversal. Only the requested names belong
/// to the rule. Each evaluation keeps its matches local to the subject.
final class NameQuery<T extends Object> {
  /// Keeps duplicates for diagnostics and a distinct set for membership tests.
  NameQuery(
    List<String> names, {
    required this.scan,
    required this.label,
    required this.missing,
  }) : _names = List.unmodifiable(names),
       _requested = Set.unmodifiable(names);

  final List<String> _names;
  final Set<String> _requested;

  /// Scans one subject, stopping at the first match when requested.
  final Set<String> Function(T, HeimdallProject, Set<String>, {required bool firstMatchOnly}) scan;

  /// Description of one positive requirement.
  final String Function(String) label;

  /// Original single-name finding for an absent match.
  final HeimdallValidationInfo Function(T, String) missing;

  bool _any(T item, HeimdallProject project) => scan(item, project, _requested, firstMatchOnly: true).isNotEmpty;

  /// Checks a single name without constructing a composite predicate.
  HeimdallPredicate<T> get matches => HeimdallPredicate(label(_names.single), _any);

  /// Rejects the first matching name.
  HeimdallPredicate<T> get doesNotMatch => HeimdallPredicate('not ${label(_names.single)}', (item, project) => !_any(item, project));

  /// Checks a single name and reports its absence.
  HeimdallCondition<T> get requireMatch => HeimdallCondition(label(_names.single), (item, project) {
    final passed = _any(item, project);
    return HeimdallFindings(subject: item, passed: passed, findings: [if (!passed) missing(item, _names.single)]);
  });

  /// Compose once over name membership, then scan each subject once.
  HeimdallPredicate<T> predicate(
    HeimdallPredicate<Set<String>> Function(Iterable<HeimdallPredicate<Set<String>>>) combine, {
    bool firstMatchOnly = false,
  }) {
    final combined = combine(
      _requested.map((name) => HeimdallPredicate<Set<String>>(label(name), (found, _) => found.contains(name))),
    );
    return HeimdallPredicate(combined.description, (item, project) {
      final found = scan(item, project, _requested, firstMatchOnly: firstMatchOnly);
      return combined.test(found, project);
    });
  }

  /// Reuse all alternatives when none of the requested names are present.
  HeimdallCondition<T> anyCondition(
    String description,
    HeimdallCondition<T> Function(Iterable<HeimdallCondition<T>>, String) combine,
  ) {
    final alternatives = combine(_names.map(_absent), description);
    return HeimdallCondition(description, (item, project) {
      if (_any(item, project)) {
        return HeimdallFindings(subject: item, passed: true);
      }
      return alternatives.evaluate(item, project);
    });
  }

  HeimdallCondition<T> _absent(String name) => HeimdallCondition(
    label(name),
    (item, _) => HeimdallFindings(subject: item, passed: false, findings: [missing(item, name)]),
  );

  /// Keep the original subject and query order, including duplicate diagnostics.
  HeimdallCondition<T> condition(
    String description,
    HeimdallCondition<T> Function(Iterable<HeimdallCondition<T>>, String) combine, {
    bool prohibited = false,
  }) {
    // Only violations need child diagnostics. In particular, noneOf must
    // never build a missing-name message for every absent name on success.
    final checks = [
      for (final name in _names)
        (
          name: name,
          condition: prohibited ? HeimdallCondition<T>(label(name), (item, _) => HeimdallFindings(subject: item, passed: true)) : _absent(name),
        ),
    ];
    return HeimdallCondition(description, (item, project) {
      final found = scan(item, project, _requested, firstMatchOnly: false);
      if (prohibited ? found.isEmpty : found.length == _requested.length) {
        return HeimdallFindings(subject: item, passed: true);
      }
      final violations = checks.where((check) => found.contains(check.name) == prohibited);
      return combine(violations.map((check) => check.condition), description).evaluate(item, project);
    });
  }
}
