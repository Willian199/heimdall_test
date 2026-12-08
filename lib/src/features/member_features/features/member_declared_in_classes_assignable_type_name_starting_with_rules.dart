import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesAssignableStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that assignable to type name starting with [prefix].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
    return areDeclaredInClassesThat(_classAssignableToTypeNameStartingWith(prefix));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableToTypeNameStartingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableToTypeNameStartingWith(prefix));
  }

  /// Selects members declared in classes that assignable to type name starting with any value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithAnyOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map(_classAssignableToTypeNameStartingWith),
        description: 'assignable to type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name starting with every value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithAllOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(_classAssignableToTypeNameStartingWith),
        description: 'assignable to type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name starting with none of [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithNoneOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(_classAssignableToTypeNameStartingWith),
        description: 'assignable to type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesAssignableStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that assignable to type name starting with [prefix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
    return beDeclaredInClassesThat(_classAssignableToTypeNameStartingWith(prefix));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableToTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
    return satisfy(_memberShouldNotBeDeclaredInClassesAssignableToTypeNameStartingWith(prefix));
  }

  /// Requires members to be declared in classes that assignable to type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithAnyOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_classAssignableToTypeNameStartingWith).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithAllOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_classAssignableToTypeNameStartingWith).map(memberShouldBeDeclaredInClassesThat),
        description: 'assignable to type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithNoneOf(Iterable<String> prefixes) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_classAssignableToTypeNameStartingWith).map(memberShouldBeDeclaredInClassesThat),
        description: 'assignable to type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAssignableToTypeNameStartingWith(String prefix) {
  return HeimdallPredicate(
    'assignable to type name starting with $prefix',
    (item, project) => item.node.isAssignableToTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
  final classPredicate = _classAssignableToTypeNameStartingWith(prefix);
  return prohibitedMemberCondition(
    'be declared in classes that ${classPredicate.description}',
    (item, project) => classPredicate.test(project.declarationOf(item.owner), project),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableToTypeNameStartingWith(String prefix) {
  final classPredicate = _classAssignableToTypeNameStartingWith(prefix);
  return HeimdallPredicate(
    'not be declared in classes assignable to type name starting with $prefix',
    (item, project) => !classPredicate.test(project.declarationOf(item.owner), project),
  );
}
