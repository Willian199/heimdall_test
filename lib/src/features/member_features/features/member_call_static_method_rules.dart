import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/static_method_query.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for static method invocation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallStaticMethodPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that call [methodName] on [targetType].
  MemberPredicateBuilder callStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).matches);
  }

  /// Selects members that do not satisfy `callStaticMethod`.
  MemberPredicateBuilder notCallStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).doesNotMatch);
  }

  /// Selects executable members that call every method in [methodNames] on [targetType].
  MemberPredicateBuilder callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.allOf(
          checks,
          description: 'call all static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
      ),
    );
  }

  /// Selects executable members that call at least one method in [methodNames] on [targetType].
  MemberPredicateBuilder callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.anyOf(
          checks,
          description: 'call any static method ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
        firstMatchOnly: true,
      ),
    );
  }

  /// Selects executable members that call none of [methodNames] on [targetType].
  MemberPredicateBuilder callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.noneOf(
          checks,
          description: 'call no static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
        firstMatchOnly: true,
      ),
    );
  }
}

/// Condition-side DSL for static method invocation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallStaticMethodShouldRules on MemberShouldBuilder {
  /// Requires executable members to call [methodName] on [targetType].
  HeimdallRule<HeimdallMember> callStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallMember>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).requireMatch);
  }

  /// Requires members not to satisfy `callStaticMethod`.
  HeimdallRule<HeimdallMember> notCallStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      memberPredicateCondition(
        staticMethodQuery<HeimdallMember>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).matches,
        prohibited: true,
      ),
    );
  }

  /// Requires executable members to call every method in [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).condition(
        'call all static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.allOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to call at least one method in [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).anyCondition(
        'call any static method ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.anyOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to call none of [methodNames] on [targetType].
  HeimdallRule<HeimdallMember> callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallMember>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).condition(
        'call no static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.noneOf(checks, description: description),
        prohibited: true,
      ),
    );
  }
}
