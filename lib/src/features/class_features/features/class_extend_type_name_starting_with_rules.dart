import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class superclass prefix rules.
extension ClassExtendTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend a type whose name starts with [prefix].
  ClassPredicateBuilder extendTypeNameStartingWith(String prefix) {
    return satisfy(classExtendsTypeNameStartingWith(prefix));
  }

  /// Selects classes that do not extend a type whose name starts with [prefix].
  ClassPredicateBuilder notExtendTypeNameStartingWith(String prefix) {
    return satisfy(negativeTypePredicate('not extend type name starting with $prefix', classExtendsTypeNameStartingWith(prefix)));
  }

  /// Selects classes that extend a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithAnyOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map(classExtendsTypeNameStartingWith),
        description: 'extend type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend type names starting with every prefix in [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithAllOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map(classExtendsTypeNameStartingWith),
        description: 'extend type names starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend no type name starting with [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithNoneOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map(classExtendsTypeNameStartingWith),
        description: 'extend type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class superclass prefix rules.
extension ClassExtendTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldExtendTypeNameStartingWith(prefix));
  }

  /// Requires matching classes to not extend a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notExtendTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldExtendTypeNameStartingWith(prefix, negated: true));
  }

  /// Requires matching classes to extend a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithAnyOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map(_classShouldExtendTypeNameStartingWith),
        description: 'extend type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithAllOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map(_classShouldExtendTypeNameStartingWith),
        description: 'extend type names starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithNoneOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map(_classShouldExtendTypeNameStartingWith),
        description: 'extend type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtendTypeNameStartingWith(String prefix, {bool negated = false}) => classTypeCondition(
  classExtendsTypeNameStartingWith(prefix),
  failureRequirement: 'extend a type name starting with $prefix',
  negated: negated,
);
