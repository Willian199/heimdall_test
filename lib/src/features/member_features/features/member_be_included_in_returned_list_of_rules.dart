import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/field_relationship_queries.dart';

const _relation = FieldRelationship('be included in a returned list of', _methodFields);

Set<String> _methodFields(HeimdallMember method) => method.returnedListFieldNames;

/// Predicate-side be included in a returned list of rules.
extension MemberBeIncludedInReturnedListOfPredicateRules on MemberPredicateBuilder {
  /// Matches the relation in the same owner.
  MemberPredicateBuilder areIncludedInReturnedListOf(String methodName) => satisfy(_relation.predicate(methodName));

  /// Rejects the relation in the same owner.
  MemberPredicateBuilder areNotIncludedInReturnedListOf(String methodName) => satisfy(_relation.predicate(methodName, prohibited: true));

  /// Matches all of [methodNames].
  MemberPredicateBuilder areIncludedInReturnedListOfAllMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.allOf(values.map(_relation.predicate)));
  }

  /// Matches any of [methodNames].
  MemberPredicateBuilder areIncludedInReturnedListOfAnyMethod(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.anyOf(values.map(_relation.predicate)));
  }

  /// Matches none of [methodNames].
  MemberPredicateBuilder areIncludedInReturnedListOfNoMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallPredicate.noneOf(values.map(_relation.predicate)));
  }
}

/// Should-side be included in a returned list of rules.
extension MemberBeIncludedInReturnedListOfShouldRules on MemberShouldBuilder {
  /// Matches the relation in the same owner.
  HeimdallRule<HeimdallMember> beIncludedInReturnedListOf(String methodName) => satisfy(_relation.condition(methodName));

  /// Rejects the relation in the same owner.
  HeimdallRule<HeimdallMember> notBeIncludedInReturnedListOf(String methodName) => satisfy(_relation.condition(methodName, prohibited: true));

  /// Matches all of [methodNames].
  HeimdallRule<HeimdallMember> beIncludedInReturnedListOfAllMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.allOf(values.map(_relation.condition)));
  }

  /// Matches any of [methodNames].
  HeimdallRule<HeimdallMember> beIncludedInReturnedListOfAnyMethod(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.anyOf(values.map(_relation.condition)));
  }

  /// Matches none of [methodNames].
  HeimdallRule<HeimdallMember> beIncludedInReturnedListOfNoMethods(Iterable<String> methodNames) {
    final values = methodNames.toNonEmptyList('methodNames');
    return satisfy(HeimdallCondition.noneOf(values.map(_relation.condition)));
  }
}
