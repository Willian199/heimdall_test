import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/class_rules/class_predicate_builder.dart';
import 'package:heimdall_test/src/core/class_rules/class_should_builder.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_constructor_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_declaration.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for constructor name prefix rules.
extension ClassHaveConstructorNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that declare a constructor name starting with [prefix].
  ClassPredicateBuilder declareConstructorWithNameStartingWith(String prefix) {
    return satisfy(classHasConstructorName('starts with $prefix', (item) => item.startsWith(prefix)));
  }

  /// Selects classes that do not declare a constructor name starting with [prefix].
  ClassPredicateBuilder notDeclareConstructorWithNameStartingWith(String prefix) {
    return satisfy(classDoesNotHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix)));
  }

  /// Selects classes that declare constructor names starting with every prefix in [prefixes].
  ClassPredicateBuilder declareConstructorWithNameStartingWithAllOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((prefix) => classHasConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have all constructor names starting with ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare at least one constructor name starting with [prefixes].
  ClassPredicateBuilder declareConstructorWithNameStartingWithAnyOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((prefix) => classHasConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have any constructor name starting with ${prefixList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare no constructor name starting with [prefixes].
  ClassPredicateBuilder declareConstructorWithNameStartingWithNoneOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((prefix) => classHasConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have no constructor name starting with ${prefixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for constructor name prefix rules.
extension ClassHaveConstructorNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to declare a constructor name starting with [prefix].
  HeimdallRule<HeimdallDeclaration> declareConstructorWithNameStartingWith(
    String prefix,
  ) {
    return satisfy(classShouldHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix)));
  }

  /// Requires matching classes to not declare a constructor name starting with [prefix].
  HeimdallRule<HeimdallDeclaration> notDeclareConstructorWithNameStartingWith(
    String prefix,
  ) {
    return satisfy(classShouldNotHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix)));
  }

  /// Requires matching classes to declare constructor names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> declareConstructorWithNameStartingWithAllOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((prefix) => classShouldHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have all constructor names starting with ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare at least one constructor name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> declareConstructorWithNameStartingWithAnyOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((prefix) => classShouldHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have any constructor name starting with ${prefixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare no constructor name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> declareConstructorWithNameStartingWithNoneOf(
    Iterable<String> prefixes,
  ) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((prefix) => classShouldHaveConstructorName('starts with $prefix', (item) => item.startsWith(prefix))),
        description: 'have no constructor name starting with ${prefixList.join(', ')}',
      ),
    );
  }
}
