import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type suffix rules.
extension ClassImplementTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name ends with [suffix].
  ClassPredicateBuilder implementTypeNameEndingWith(String suffix) {
    return satisfy(classImplementsTypeNameEndingWith(suffix));
  }

  /// Selects classes that do not implement a type whose name ends with [suffix].
  ClassPredicateBuilder notImplementTypeNameEndingWith(String suffix) {
    return satisfy(negativeTypePredicate('not implement type name ending with $suffix', classImplementsTypeNameEndingWith(suffix)));
  }

  /// Selects classes that implement a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(classImplementsTypeNameEndingWith),
        description: 'implement type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement type names ending with every suffix in [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(classImplementsTypeNameEndingWith),
        description: 'implement type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement no type name ending with [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(classImplementsTypeNameEndingWith),
        description: 'implement type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for implemented type suffix rules.
extension ClassImplementTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldImplementTypeNameEndingWith(suffix));
  }

  /// Requires matching classes to not implement a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldImplementTypeNameEndingWith(suffix, negated: true));
  }

  /// Requires matching classes to implement a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithAnyOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map(_classShouldImplementTypeNameEndingWith),
        description: 'implement type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithAllOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map(_classShouldImplementTypeNameEndingWith),
        description: 'implement type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithNoneOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map(_classShouldImplementTypeNameEndingWith),
        description: 'implement type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementTypeNameEndingWith(String suffix, {bool negated = false}) => classTypeCondition(
  classImplementsTypeNameEndingWith(suffix),
  failureRequirement: 'implement a type name ending with $suffix',
  negated: negated,
);
