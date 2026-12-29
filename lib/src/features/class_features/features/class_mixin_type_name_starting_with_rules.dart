import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class mixin prefix rules.
extension ClassMixinTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name starts with [prefix].
  ClassPredicateBuilder applyMixinTypeNameStartingWith(String prefix) {
    return satisfy(classMixesInTypeNameStartingWith(prefix));
  }

  /// Selects classes that do not mix in a type whose name starts with [prefix].
  ClassPredicateBuilder notApplyMixinTypeNameStartingWith(String prefix) {
    return satisfy(negativeTypePredicate('not apply a mixin with type name starting with $prefix', classMixesInTypeNameStartingWith(prefix)));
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
    return satisfy(_classShouldMixinTypeNameStartingWith(prefix, negated: true));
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

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameStartingWith(String prefix, {bool negated = false}) => classTypeCondition(
  classMixesInTypeNameStartingWith(prefix),
  description: 'apply a mixin with type name starting with $prefix',
  negated: negated,
);
