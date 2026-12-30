import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Predicate-side DSL for raw type reference rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReferenceTypePredicateRules on ClassPredicateBuilder {
  /// Selects classes that reference a type named [typeName].
  ClassPredicateBuilder referenceType(String typeName, {TypeResolution? resolution, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'reference type $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => _referencesType(item, project, typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that do not reference a type named [typeName].
  ClassPredicateBuilder notReferenceType(String typeName, {TypeResolution? resolution, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not reference type $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !_referencesType(item, project, typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for raw type reference rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReferenceTypeShouldRules on ClassShouldBuilder {
  /// Requires classes to reference a type named [typeName].
  HeimdallRule<HeimdallDeclaration> referenceType(
    String typeName, {
    TypeResolution? resolution,
    String? fromPackage,
  }) {
    return satisfy(
      classTypeCondition(
        HeimdallPredicate(
          'reference type $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
          (item, project) => _referencesType(item, project, typeName, resolution: resolution, fromPackage: fromPackage),
        ),
      ),
    );
  }

  /// Requires classes not to reference a type named [typeName].
  HeimdallRule<HeimdallDeclaration> notReferenceType(
    String typeName, {
    TypeResolution? resolution,
    String? fromPackage,
  }) {
    return satisfy(
      classTypeCondition(
        HeimdallPredicate(
          'not reference type $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
          (item, project) => !_referencesType(item, project, typeName, resolution: resolution, fromPackage: fromPackage),
        ),
      ),
    );
  }
}

bool _referencesType(
  HeimdallDeclaration item,
  HeimdallProject project,
  String typeName, {
  TypeResolution? resolution,
  String? fromPackage,
}) {
  final finder = _NamedTypeFinder(
    typeName,
    item.node,
    project,
    resolution: resolution,
    fromPackage: fromPackage,
  );
  item.node.accept(finder);
  return finder.found;
}

final class _NamedTypeFinder extends RecursiveAstVisitor<void> {
  _NamedTypeFinder(this.target, this.source, this.project, {required this.resolution, required this.fromPackage});

  final CompilationUnitMember source;
  final HeimdallProject project;
  final TypeResolution? resolution;
  final String? fromPackage;

  final String target;
  bool found = false;

  @override
  void visitNamedType(NamedType node) {
    if (found) {
      return;
    }
    late final unqualified = '${node.name.lexeme}${node.typeArguments?.toSource() ?? ''}${node.question == null ? '' : '?'}';
    if (resolution == TypeResolution.direct || resolution == TypeResolution.hierarchy) {
      final use = TypeUse.fromAnnotation(annotation: node, source: source);
      if (TypeNameQuery(
        project,
        resolution,
        fromPackage,
      ).names(use).any((name) => name.matchesTypeName(target))) {
        found = true;
        return;
      }
    } else if (node.toSource().matchesTypeName(target) || node.importPrefix != null && unqualified.matchesTypeName(target)) {
      final package = fromPackage;
      if (package == null || TypeAssignability.isFromPackage(TypeUse.fromAnnotation(annotation: node, source: source), project, package)) {
        found = true;
        return;
      }
    }
    super.visitNamedType(node);
  }
}
