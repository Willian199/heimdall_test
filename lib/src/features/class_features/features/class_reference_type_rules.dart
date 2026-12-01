import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/declaration_condition.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for raw type reference rules.
extension ClassReferenceTypePredicateRules on ClassPredicateBuilder {
  /// Selects classes that reference a type named [typeName].
  ClassPredicateBuilder referenceType(String typeName, {bool strictNullability = false}) {
    return satisfy(
      HeimdallPredicate(
        'reference type $typeName',
        (item, _) => _referencesType(item, typeName, strictNullability: strictNullability),
      ),
    );
  }

  /// Selects classes that do not reference a type named [typeName].
  ClassPredicateBuilder notReferenceType(String typeName, {bool strictNullability = false}) {
    return satisfy(
      HeimdallPredicate(
        'not reference type $typeName',
        (item, _) => !_referencesType(item, typeName, strictNullability: strictNullability),
      ),
    );
  }
}

/// Condition-side DSL for raw type reference rules.
extension ClassReferenceTypeShouldRules on ClassShouldBuilder {
  /// Requires classes to reference a type named [typeName].
  HeimdallRule<HeimdallDeclaration> referenceType(String typeName, {bool strictNullability = false}) {
    return satisfy(
      declarationCondition(
        'reference type $typeName',
        (item) => _referencesType(item, typeName, strictNullability: strictNullability),
      ),
    );
  }

  /// Requires classes not to reference a type named [typeName].
  HeimdallRule<HeimdallDeclaration> notReferenceType(String typeName, {bool strictNullability = false}) {
    return satisfy(
      declarationCondition(
        'not reference type $typeName',
        (item) => !_referencesType(item, typeName, strictNullability: strictNullability),
      ),
    );
  }
}

bool _referencesType(HeimdallDeclaration item, String typeName, {required bool strictNullability}) {
  final finder = _NamedTypeFinder(typeName, strictNullability: strictNullability);
  item.node.accept(finder);
  return finder.found;
}

final class _NamedTypeFinder extends RecursiveAstVisitor<void> {
  _NamedTypeFinder(this.target, {required this.strictNullability});

  final String target;
  final bool strictNullability;
  bool found = false;

  @override
  void visitNamedType(NamedType node) {
    final unqualified = '${node.name.lexeme}${node.typeArguments?.toSource() ?? ''}${node.question == null ? '' : '?'}';
    if (node.toSource().matchesTypeName(target, strictNullability: strictNullability) ||
        unqualified.matchesTypeName(target, strictNullability: strictNullability)) {
      found = true;
    }
    super.visitNamedType(node);
  }
}
