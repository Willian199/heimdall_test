import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_dependency_rule_helpers.dart';

/// Predicate-side DSL for positive class declaration dependency rules.
extension ClassDependOnClassesThatPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on targets matching [targetPredicate].
  ClassPredicateBuilder dependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classDependsOnClassesThat(targetPredicate));
  }

  /// Selects declarations that do not depend on targets matching [targetPredicate].
  ClassPredicateBuilder notDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(
      classDoesNotDependOnTarget(
        targetPredicate,
        description: 'not depend on classes that ${targetPredicate.description}',
      ),
    );
  }

  /// Selects declarations that depend on all target predicate groups in [targetPredicates].
  ClassPredicateBuilder dependOnClassesMatchingAllOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallPredicate.allOf(
        predicateList.map(_classDependsOnClassesThat),
        description: 'depend on all classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on at least one target predicate in [targetPredicates].
  ClassPredicateBuilder dependOnClassesMatchingAnyOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallPredicate.anyOf(
        predicateList.map(_classDependsOnClassesThat),
        description: 'depend on any classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on none of [targetPredicates].
  ClassPredicateBuilder dependOnClassesMatchingNoneOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallPredicate.noneOf(
        predicateList.map(_classDependsOnClassesThat),
        description: 'depend on no classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for positive class declaration dependency rules.
extension ClassDependOnClassesThatShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on classes selected by [targetPredicate].
  HeimdallRule<HeimdallDeclaration> dependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classShouldDependOnClassesThat(targetPredicate));
  }

  /// Requires matching classes to not depend on classes selected by [targetPredicate].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classShouldNotDependOnClassesThat(targetPredicate));
  }

  /// Requires matching classes to depend on all target predicate groups in [targetPredicates].
  HeimdallRule<HeimdallDeclaration> dependOnClassesMatchingAllOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallCondition.allOf(
        predicateList.map(_classShouldDependOnClassesThat),
        description: 'depend on all classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on at least one target predicate in [targetPredicates].
  HeimdallRule<HeimdallDeclaration> dependOnClassesMatchingAnyOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallCondition.anyOf(
        predicateList.map(_classShouldDependOnClassesThat),
        description: 'depend on any classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on none of [targetPredicates].
  HeimdallRule<HeimdallDeclaration> dependOnClassesMatchingNoneOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallCondition.noneOf(
        predicateList.map(_classShouldDependOnClassesThat),
        description: 'depend on no classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classDependsOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return classDependsOnTarget(
    targetPredicate,
    description: 'depend on classes that ${targetPredicate.description}',
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldDependOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return classShouldDependOnTarget(
    targetPredicate,
    description: 'depend on classes that ${targetPredicate.description}',
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotDependOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return classShouldNotDependOnTarget(
    targetPredicate,
    description: 'not depend on classes that ${targetPredicate.description}',
  );
}
