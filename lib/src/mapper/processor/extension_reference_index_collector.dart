import 'package:heimdall_test/heimdall_test.dart';

/// Records receiver accesses that can later participate in extension lookup.
///
/// Supports explicit method/property targets, prefixed identifiers, binary
/// operators and index operations. Cascade access uses its effective receiver.
/// Prefix syntax is not yet classified as an import or a local value.
///
/// The value-reference collector tracks candidate names for top-level value
/// dependencies; this collector supplies receiver and member/operator spelling
/// for extension applicability queries, without inferring the receiver's type.
final class ExtensionAccessCollector {
  /// Collects written accesses once, independently of visible extension candidates.
  ///
  /// Iterates [expressions] in the supplied order and returns immutable records
  /// sharing the original AST. Index updates may emit both `[]` and `[]=` records;
  /// getter/setter flags and null-aware syntax are preserved for supported forms.
  /// No extension is selected, and accesses outside these supported expression
  /// kinds are not reconstructed or semantically inferred.
  static List<ExtensionAccessOccurrence> collectAccesses(Iterable<Expression> expressions) {
    final accesses = <ExtensionAccessOccurrence>[];

    for (final expression in expressions) {
      switch (expression) {
        case MethodInvocation(:final realTarget, :final methodName, :final isNullAware) when realTarget != null:
          accesses.add((
            node: expression,
            receiver: realTarget,
            name: methodName.name,
            read: true,
            write: false,
            nullAware: isNullAware,
          ));

        case PropertyAccess(:final realTarget, :final propertyName):
          accesses.add((
            node: expression,
            receiver: realTarget,
            name: propertyName.name,
            read: propertyName.inGetterContext(),
            write: propertyName.inSetterContext(),
            nullAware: expression.isNullAware,
          ));

        case PrefixedIdentifier(:final prefix, :final identifier):
          accesses.add((
            node: expression,
            receiver: prefix,
            name: identifier.name,
            read: identifier.inGetterContext(),
            write: identifier.inSetterContext(),
            nullAware: false,
          ));

        case BinaryExpression(:final leftOperand, :final operator):
          accesses.add((
            node: expression,
            receiver: leftOperand,
            name: operator.lexeme,
            read: true,
            write: false,
            nullAware: false,
          ));

        case IndexExpression(:final realTarget, :final isNullAware):
          if (expression.inGetterContext()) {
            accesses.add((
              node: expression,
              receiver: realTarget,
              name: '[]',
              read: true,
              write: false,
              nullAware: isNullAware,
            ));
          }

          if (expression.inSetterContext()) {
            accesses.add((
              node: expression,
              receiver: realTarget,
              name: '[]=',
              read: false,
              write: true,
              nullAware: isNullAware,
            ));
          }
      }
    }

    return List.unmodifiable(accesses);
  }
}
