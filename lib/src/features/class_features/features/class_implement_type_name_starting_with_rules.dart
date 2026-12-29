import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type prefix rules.
extension ClassImplementStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name starts with [prefix].
  ClassPredicateBuilder implementTypeNameStartingWith(String prefix) {
    return satisfy(classImplementsTypeNameStartingWith(prefix));
  }

  /// Selects classes that do not implement a type whose name starts with [prefix].
  ClassPredicateBuilder notImplementTypeNameStartingWith(String prefix) {
    return satisfy(negativeTypePredicate('not implement type name starting with $prefix', classImplementsTypeNameStartingWith(prefix)));
  }

  /// Selects classes that implement a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithAnyOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map(classImplementsTypeNameStartingWith),
        description: 'implement type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement type names starting with every prefix in [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithAllOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map(classImplementsTypeNameStartingWith),
        description: 'implement type name starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement no type name starting with [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithNoneOf(Iterable<String> prefixes) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map(classImplementsTypeNameStartingWith),
        description: 'implement type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for implemented type prefix rules.
extension ClassImplementStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldImplementStartingWith(prefix));
  }

  /// Requires matching classes to not implement a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameStartingWith(String prefix) {
    return satisfy(_classShouldImplementStartingWith(prefix, negated: true));
  }

  /// Requires matching classes to implement a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithAnyOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map(_classShouldImplementStartingWith),
        description: 'implement type name starting with any of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithAllOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map(_classShouldImplementStartingWith),
        description: 'implement type name starting with all of ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithNoneOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map(_classShouldImplementStartingWith),
        description: 'implement type name starting with none of ${prefixList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementStartingWith(String prefix, {bool negated = false}) => classTypeCondition(
  classImplementsTypeNameStartingWith(prefix),
  failureRequirement: 'implement a type name starting with $prefix',
  negated: negated,
);
