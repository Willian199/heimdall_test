import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for class mixin prefix rules.
extension ClassMixinTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name starts with [prefix].
  ClassPredicateBuilder applyMixinTypeNameStartingWith(String prefix) {
    return satisfy(classMixesInTypeNameStartingWith(prefix));
  }

  /// Selects classes that do not mix in a type whose name starts with [prefix].
  ClassPredicateBuilder notApplyMixinTypeNameStartingWith(String prefix) {
    return satisfy(_classDoesNotMixinTypeNameStartingWith(prefix));
  }

  /// Selects classes that mix in a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithAnyOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map(classMixesInTypeNameStartingWith),
        description: 'apply a mixin with type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in type names starting with every prefix in [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithAllOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map(classMixesInTypeNameStartingWith),
        description: 'apply mixins with type names starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in no type name starting with [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithNoneOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map(classMixesInTypeNameStartingWith),
        description: 'apply a mixin with type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class mixin prefix rules.
extension ClassMixinTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldMixinTypeNameStartingWith(prefix));
  }

  /// Requires matching classes to not mix in a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldNotMixinTypeNameStartingWith(prefix));
  }

  /// Requires matching classes to mix in a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithAnyOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map(_classShouldMixinTypeNameStartingWith),
        description: 'apply a mixin with type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithAllOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map(_classShouldMixinTypeNameStartingWith),
        description: 'apply mixins with type names starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithNoneOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map(_classShouldMixinTypeNameStartingWith),
        description: 'apply a mixin with type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotMixinTypeNameStartingWith(
  String prefix,
) {
  return HeimdallPredicate(
    'not apply a mixin with type name starting with $prefix',
    (item, project) => !item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameStartingWith(
  String prefix,
) {
  return HeimdallCondition('apply a mixin with type name starting with $prefix', (item, project) {
    final findings = item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should apply a mixin with type name starting with $prefix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotMixinTypeNameStartingWith(
  String prefix,
) {
  return HeimdallCondition('not apply a mixin with type name starting with $prefix', (item, project) {
    final findings = !item.node.mixesInTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should not apply a mixin with type name starting with $prefix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
