import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/assignability/compilation_unit_member_extension.dart';

/// Predicate-side DSL for exact class implementation rules.
extension ClassImplementPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement [typeName].
  ClassPredicateBuilder implement(String typeName) {
    return satisfy(classImplements(typeName));
  }

  /// Selects classes that do not implement [typeName].
  ClassPredicateBuilder notImplement(String typeName) {
    return satisfy(_classDoesNotImplement(typeName));
  }

  /// Selects classes that implement at least one type in [typeNames].
  ClassPredicateBuilder implementAnyOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map(classImplements),
        description: 'implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement every type in [typeNames].
  ClassPredicateBuilder implementAllOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map(classImplements),
        description: 'implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement none of [typeNames].
  ClassPredicateBuilder implementNoneOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map(classImplements),
        description: 'implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact class implementation rules.
extension ClassImplementShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement [typeName].
  HeimdallRule<HeimdallDeclaration> implement(String typeName) {
    return satisfy(_classShouldImplement(typeName));
  }

  /// Requires matching classes to not implement [typeName].
  HeimdallRule<HeimdallDeclaration> notImplement(String typeName) {
    return satisfy(_classShouldNotImplement(typeName));
  }

  /// Requires matching classes to implement at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAnyOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map(_classShouldImplement),
        description: 'implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAllOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map(_classShouldImplement),
        description: 'implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement none of [typeNames].
  HeimdallRule<HeimdallDeclaration> implementNoneOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map(_classShouldImplement),
        description: 'implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotImplement(String typeName) {
  return HeimdallPredicate(
    'not implement $typeName',
    (item, project) => !item.node.instantiatedTypeHasRelationship(typeName, project, relationship: 'implements'),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplement(
  String typeName,
) {
  return HeimdallCondition('implement $typeName', (item, project) {
    final findings = item.node.instantiatedTypeHasRelationship(typeName, project, relationship: 'implements')
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should implement $typeName',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotImplement(
  String typeName,
) {
  return HeimdallCondition('not implement $typeName', (item, project) {
    final findings = !item.node.instantiatedTypeHasRelationship(typeName, project, relationship: 'implements')
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should not implement $typeName',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
