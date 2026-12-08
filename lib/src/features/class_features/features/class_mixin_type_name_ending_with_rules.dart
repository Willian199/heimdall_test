import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for class mixin suffix rules.
extension ClassMixinTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name ends with [suffix].
  ClassPredicateBuilder applyMixinTypeNameEndingWith(String suffix) {
    return satisfy(classMixesInTypeNameEndingWith(suffix));
  }

  /// Selects classes that do not mix in a type whose name ends with [suffix].
  ClassPredicateBuilder notApplyMixinTypeNameEndingWith(String suffix) {
    return satisfy(_classDoesNotMixinTypeNameEndingWith(suffix));
  }

  /// Selects classes that mix in a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(classMixesInTypeNameEndingWith),
        description: 'apply a mixin with type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in type names ending with every suffix in [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(classMixesInTypeNameEndingWith),
        description: 'apply mixins with type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in no type name ending with [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(classMixesInTypeNameEndingWith),
        description: 'apply a mixin with type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class mixin suffix rules.
extension ClassMixinTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldMixinTypeNameEndingWith(suffix));
  }

  /// Requires matching classes to not mix in a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldNotMixinTypeNameEndingWith(suffix));
  }

  /// Requires matching classes to mix in a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithAnyOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map(_classShouldMixinTypeNameEndingWith),
        description: 'apply a mixin with type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithAllOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map(_classShouldMixinTypeNameEndingWith),
        description: 'apply mixins with type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithNoneOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map(_classShouldMixinTypeNameEndingWith),
        description: 'apply a mixin with type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotMixinTypeNameEndingWith(
  String suffix,
) {
  return HeimdallPredicate(
    'not apply a mixin with type name ending with $suffix',
    (item, project) => !item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameEndingWith(
  String suffix,
) {
  return HeimdallCondition('apply a mixin with type name ending with $suffix', (item, project) {
    final findings = item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should apply a mixin with type name ending with $suffix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotMixinTypeNameEndingWith(
  String suffix,
) {
  return HeimdallCondition('not apply a mixin with type name ending with $suffix', (item, project) {
    final findings = !item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should not apply a mixin with type name ending with $suffix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
