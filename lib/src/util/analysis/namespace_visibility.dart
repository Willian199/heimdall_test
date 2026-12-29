import 'package:analyzer/dart/ast/ast.dart';
import 'package:meta/meta.dart';

/// Getter and setter names visible along one export path.
///
/// Open namespaces store only the excluded names. Closed namespaces store
/// the names that can still be reached through this path.
@internal
final class NamespaceVisibility {
  const NamespaceVisibility(this.open, this.names);

  final bool open;
  final Set<(String, bool)> names;

  bool get isEmpty => !open && names.isEmpty;

  bool contains((String, bool) name) => open != names.contains(name);

  NamespaceVisibility without(Set<(String, bool)> excluded) {
    if (excluded.isEmpty) {
      return this;
    }

    final remaining = open ? names.union(excluded) : names.difference(excluded);

    return NamespaceVisibility(open, remaining);
  }

  NamespaceVisibility restrict(Iterable<Combinator> combinators) {
    var result = this;

    for (final combinator in combinators) {
      final identifiers = combinator is ShowCombinator ? combinator.shownNames : (combinator as HideCombinator).hiddenNames;
      final selected = {
        for (final identifier in identifiers) ...[
          (identifier.name, false),
          (identifier.name, true),
        ],
      };

      if (combinator is ShowCombinator) {
        final visible = result.open ? selected.difference(result.names) : result.names.intersection(selected);
        result = NamespaceVisibility(false, visible);
      } else {
        result = result.without(selected);
      }
    }

    return result;
  }

  NamespaceVisibility union(NamespaceVisibility other) => switch ((open, other.open)) {
    (true, true) => NamespaceVisibility(true, names.intersection(other.names)),
    (true, false) => NamespaceVisibility(true, names.difference(other.names)),
    (false, true) => NamespaceVisibility(true, other.names.difference(names)),
    (false, false) => NamespaceVisibility(false, names.union(other.names)),
  };

  NamespaceVisibility difference(NamespaceVisibility other) => switch ((open, other.open)) {
    (true, true) => NamespaceVisibility(false, other.names.difference(names)),
    (true, false) => NamespaceVisibility(true, names.union(other.names)),
    (false, true) => NamespaceVisibility(false, names.intersection(other.names)),
    (false, false) => NamespaceVisibility(false, names.difference(other.names)),
  };
}
