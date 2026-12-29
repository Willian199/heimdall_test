import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class mixin suffix rules.
extension ClassMixinTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name ends with [suffix].
  ClassPredicateBuilder applyMixinTypeNameEndingWith(String suffix) {
    return satisfy(classMixesInTypeNameEndingWith(suffix));
  }

  /// Selects classes that do not mix in a type whose name ends with [suffix].
  ClassPredicateBuilder notApplyMixinTypeNameEndingWith(String suffix) {
    return satisfy(negativeTypePredicate('not apply a mixin with type name ending with $suffix', classMixesInTypeNameEndingWith(suffix)));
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
    return satisfy(_classShouldMixinTypeNameEndingWith(suffix, negated: true));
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

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameEndingWith(String suffix, {bool negated = false}) => classTypeCondition(
  classMixesInTypeNameEndingWith(suffix),
  description: 'apply a mixin with type name ending with $suffix',
  negated: negated,
);
