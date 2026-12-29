import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class superclass suffix rules.
extension ClassExtendTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend a type whose name ends with [suffix].
  ClassPredicateBuilder extendTypeNameEndingWith(String suffix) {
    return satisfy(classExtendsTypeNameEndingWith(suffix));
  }

  /// Selects classes that do not extend a type whose name ends with [suffix].
  ClassPredicateBuilder notExtendTypeNameEndingWith(String suffix) {
    return satisfy(negativeTypePredicate('not extend type name ending with $suffix', classExtendsTypeNameEndingWith(suffix)));
  }

  /// Selects classes that extend a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder extendTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(classExtendsTypeNameEndingWith),
        description: 'extend type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend type names ending with every suffix in [suffixes].
  ClassPredicateBuilder extendTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(classExtendsTypeNameEndingWith),
        description: 'extend type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend no type name ending with [suffixes].
  ClassPredicateBuilder extendTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(classExtendsTypeNameEndingWith),
        description: 'extend type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class superclass suffix rules.
extension ClassExtendTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> extendTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldExtendTypeNameEndingWith(suffix));
  }

  /// Requires matching classes to not extend a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notExtendTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldExtendTypeNameEndingWith(suffix, negated: true));
  }

  /// Requires matching classes to extend a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameEndingWithAnyOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map(_classShouldExtendTypeNameEndingWith),
        description: 'extend type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameEndingWithAllOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map(_classShouldExtendTypeNameEndingWith),
        description: 'extend type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameEndingWithNoneOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map(_classShouldExtendTypeNameEndingWith),
        description: 'extend type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtendTypeNameEndingWith(String suffix, {bool negated = false}) => classTypeCondition(
  classExtendsTypeNameEndingWith(suffix),
  failureRequirement: 'extend a type name ending with $suffix',
  negated: negated,
);
