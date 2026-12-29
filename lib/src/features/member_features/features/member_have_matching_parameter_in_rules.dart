import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/field_relationship_queries.dart';

const _relation = FieldRelationship('have a matching parameter in', _methodFields);

Set<String> _methodFields(HeimdallMember method) => method.parameterNames;

/// Predicate-side have a matching parameter in rules.
extension MemberHaveMatchingParameterInPredicateRules on MemberPredicateBuilder {
  /// Matches the relation in the same owner.
  MemberPredicateBuilder haveMatchingParameterIn(String methodName) => satisfy(_relation.predicate(methodName));

  /// Rejects the relation in the same owner.
  MemberPredicateBuilder notHaveMatchingParameterIn(String methodName) => satisfy(_relation.predicate(methodName, prohibited: true));

  /// Matches all of [methodNames].
  MemberPredicateBuilder haveMatchingParameterInAllMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.allOf(values.map(_relation.predicate)));
  }

  /// Matches any of [methodNames].
  MemberPredicateBuilder haveMatchingParameterInAnyMethod(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.anyOf(values.map(_relation.predicate)));
  }

  /// Matches none of [methodNames].
  MemberPredicateBuilder haveMatchingParameterInNoMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.noneOf(values.map(_relation.predicate)));
  }
}

/// Should-side have a matching parameter in rules.
extension MemberHaveMatchingParameterInShouldRules on MemberShouldBuilder {
  /// Matches the relation in the same owner.
  HeimdallRule<HeimdallMember> haveMatchingParameterIn(String methodName) => satisfy(_relation.condition(methodName));

  /// Rejects the relation in the same owner.
  HeimdallRule<HeimdallMember> notHaveMatchingParameterIn(String methodName) => satisfy(_relation.condition(methodName, prohibited: true));

  /// Matches all of [methodNames].
  HeimdallRule<HeimdallMember> haveMatchingParameterInAllMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.allOf(values.map(_relation.condition)));
  }

  /// Matches any of [methodNames].
  HeimdallRule<HeimdallMember> haveMatchingParameterInAnyMethod(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.anyOf(values.map(_relation.condition)));
  }

  /// Matches none of [methodNames].
  HeimdallRule<HeimdallMember> haveMatchingParameterInNoMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.noneOf(values.map(_relation.condition)));
  }
}
