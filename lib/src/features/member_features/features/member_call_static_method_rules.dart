import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/static_method_query.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';

/// Predicate-side DSL for static method invocation rules.
extension MemberCallStaticMethodPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that call [methodName] on [targetType].
  MemberPredicateBuilder callStaticMethod(String targetType, String methodName) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName]).matches);
  }

  /// Selects members that do not satisfy `callStaticMethod`.
  MemberPredicateBuilder notCallStaticMethod(String targetType, String methodName) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName]).doesNotMatch);
  }

  /// Selects executable members that call every method in [methodNames] on [targetType].
  MemberPredicateBuilder callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.allOf(checks, description: 'call all static methods ${methodList.join(', ')} on $targetType'),
      ),
    );
  }

  /// Selects executable members that call at least one method in [methodNames] on [targetType].
  MemberPredicateBuilder callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.anyOf(checks, description: 'call any static method ${methodList.join(', ')} on $targetType'),
        firstMatchOnly: true,
      ),
    );
  }

  /// Selects executable members that call none of [methodNames] on [targetType].
  MemberPredicateBuilder callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.noneOf(checks, description: 'call no static methods ${methodList.join(', ')} on $targetType'),
        firstMatchOnly: true,
      ),
    );
  }
}

/// Condition-side DSL for static method invocation rules.
extension MemberCallStaticMethodShouldRules on MemberShouldBuilder {
  /// Requires executable members to call [methodName] on [targetType].
  HeimdallRule<HeimdallMember> callStaticMethod(
    String targetType,
    String methodName,
  ) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName]).requireMatch);
  }

  /// Requires members not to satisfy `callStaticMethod`.
  HeimdallRule<HeimdallMember> notCallStaticMethod(
    String targetType,
    String methodName,
  ) {
    return satisfy(
      memberPredicateCondition(
        staticMethodQuery<HeimdallMember>(targetType, [methodName]).matches,
        prohibited: true,
      ),
    );
  }

  /// Requires executable members to call every method in [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).condition(
        'call all static methods ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.allOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to call at least one method in [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).anyCondition(
        'call any static method ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.anyOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to call none of [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList).condition(
        'call no static methods ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.noneOf(checks, description: description),
        prohibited: true,
      ),
    );
  }
}
