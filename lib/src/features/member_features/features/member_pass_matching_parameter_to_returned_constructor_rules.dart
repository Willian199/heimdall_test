import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/field_relationship_queries.dart';

const _relation = FieldRelationship('pass matching parameter to returned constructor in', _methodFields);

Set<String> _methodFields(HeimdallMember method) => method.forwardedConstructorFieldNames;

/// Selects fields forwarded through their matching method parameter to a
/// named argument of a returned constructor of the same class.
extension MemberForwardParameterPredicateRules on MemberPredicateBuilder {
  /// Selects fields forwarded in every return of [methodName].
  MemberPredicateBuilder passMatchingParameterToReturnedConstructorIn(String methodName) => satisfy(
    HeimdallPredicate(
      'pass matching parameter to returned constructor in $methodName',
      (item, _) => item.isField && _relation.matches(item, methodName),
    ),
  );

  /// Selects fields not forwarded in every return of [methodName].
  MemberPredicateBuilder notPassMatchingParameterToReturnedConstructorIn(String methodName) => satisfy(
    HeimdallPredicate(
      'not pass matching parameter to returned constructor in $methodName',
      (item, _) => item.isField && !_relation.matches(item, methodName),
    ),
  );
}

/// Checks whether the selected method forwards matching parameters on every return.
extension MemberForwardParameterShouldRules on MemberShouldBuilder {
  /// Requires every field to be forwarded in every return of [methodName].
  HeimdallRule<HeimdallMember> passMatchingParameterToReturnedConstructorIn(String methodName) => satisfy(_relation.condition(methodName));

  /// Requires at least one field not to be forwarded in [methodName].
  HeimdallRule<HeimdallMember> notPassMatchingParameterToReturnedConstructorIn(String methodName) =>
      satisfy(_relation.condition(methodName, prohibited: true));
}
