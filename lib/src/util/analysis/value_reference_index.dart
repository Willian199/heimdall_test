import 'package:analyzer/dart/element/element.dart';
import 'package:heimdall_test/src/core.dart';

/// Collects value references for each query, grouped by import prefix and symbol name.
///
/// Resolved elements take precedence over syntax. Syntax is used for unresolved
/// occurrences and for the alternative branches of conditional imports.
final class ValueReferenceIndex {
  /// Indexes the expressions in the declaration, respecting lexical and member scopes.
  ValueReferenceIndex(this._item, this._project);

  final HeimdallDeclaration _item;

  Iterable<SimpleIdentifier> _references(String? prefixName, String name) sync* {
    for (final occurrence in _item.valueReferences) {
      if (occurrence.reference.name != name || occurrence.prefix?.name != prefixName) {
        continue;
      }

      final binding = occurrence.prefix ?? occurrence.reference;

      if (occurrence.reference.element == null && binding.hasValueReceiver(binding.name, _project, owner: _item)) {
        continue;
      }

      yield occurrence.reference;
    }
  }

  final HeimdallProject _project;

  /// Whether a visible symbol is read, written, invoked, or torn off.
  bool references(DeclarationSymbol symbol, Directive directive) {
    final prefix = directive is ImportDirective ? directive.prefix?.name : null;
    return _references(prefix, symbol.name).any((reference) {
      if (symbol.kind == DeclarationSymbolKind.getter && !reference.inGetterContext() ||
          symbol.kind == DeclarationSymbolKind.setter && !reference.inSetterContext()) {
        return false;
      }

      final element = reference.element;

      if (element != null && symbol.element != null && directive.targetUris.length == 1) {
        return element == symbol.element ||
            symbol.kind == DeclarationSymbolKind.variable && element is PropertyAccessorElement && element.variable == symbol.element;
      }

      return true;
    });
  }
}
