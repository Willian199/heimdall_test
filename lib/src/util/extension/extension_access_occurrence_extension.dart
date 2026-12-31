import 'package:analyzer/dart/element/element.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// Reads supplied semantic elements without retaining resolution results.
extension ExtensionAccessOccurrenceSemantics on ExtensionAccessOccurrence {
  /// Supplied analyzer element for this occurrence, when its AST was resolved.
  Element? get element => switch (node) {
    MethodInvocation(:final methodName) => methodName.element,
    PropertyAccess(:final propertyName) => propertyName.element,
    PrefixedIdentifier(:final identifier) => identifier.element,
    BinaryExpression(:final element) || IndexExpression(:final element) => element,
    _ => null,
  };
}
