import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/simple_identifier_extension.dart';

/// Collects supported value-name accesses from an existing expression traversal.
///
/// Unqualified identifiers, prefixed identifiers and supported non-cascaded calls
/// retain their read/write context. Names inside type and constructor-name syntax
/// are excluded. A prefix is kept as syntax: it may later resolve to an import
/// alias or a receiver rather than a top-level declaration.
///
/// Unlike `DeclarationReferenceCollector`, this output describes value access
/// modes; it does not carry declaration-local shadowing flags or type occurrences.
final class ValueReferenceCollector {
  /// Collects written value occurrences without resolving their bindings.
  ///
  /// [expressions] is normally the declaration model's shared expression list.
  /// The result follows the supplied order and may retain multiple records
  /// referring to the same identifier through different input expressions.
  /// The immutable list is suitable for the model's lazy field; this method
  /// neither traverses missing expressions nor looks up a symbol's destination.
  static List<ValueReferenceOccurrence> collectOccurrences(Iterable<Expression> expressions) {
    final references = <ValueReferenceOccurrence>[];

    for (final expression in expressions) {
      final candidate = switch (expression) {
        MethodInvocation(:final target, :final methodName, isCascaded: false) when target == null => (reference: methodName, prefix: null),
        MethodInvocation(:SimpleIdentifier target, :final methodName, isCascaded: false) => (reference: methodName, prefix: target),
        PrefixedIdentifier(:final prefix, :final identifier) => (reference: identifier, prefix: prefix),
        SimpleIdentifier()
            when expression.isValueReference &&
                !(expression.parent is PropertyAccess && identical((expression.parent! as PropertyAccess).propertyName, expression)) &&
                !(expression.parent is PrefixedIdentifier && identical((expression.parent! as PrefixedIdentifier).identifier, expression)) =>
          (reference: expression, prefix: null),
        _ => null,
      };

      if (candidate != null && expression.thisOrAncestorMatching((node) => node is NamedType || node is ConstructorName) == null) {
        references.add((
          reference: candidate.reference,
          prefix: candidate.prefix,
          read: candidate.reference.inGetterContext(),
          write: candidate.reference.inSetterContext(),
        ));
      }
    }

    return List.unmodifiable(references);
  }
}
