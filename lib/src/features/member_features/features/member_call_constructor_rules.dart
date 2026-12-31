import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for executable constructor call rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that call constructor [typeName].
  MemberPredicateBuilder callConstructor(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberMatchesCallConstructor(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `callConstructor`.
  MemberPredicateBuilder notCallConstructor(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not call constructor $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !_memberCallsConstructor(item, typeName, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects executable members that call every constructor in [typeNames].
  MemberPredicateBuilder callAllConstructors(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _memberMatchesCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call all constructors ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that call at least one constructor in [typeNames].
  MemberPredicateBuilder callAnyConstructor(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _memberMatchesCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call any constructor ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that call none of the constructors in [typeNames].
  MemberPredicateBuilder callNoConstructors(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _memberMatchesCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call no constructors ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for executable constructor call rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorShouldRules on MemberShouldBuilder {
  /// Requires executable members to call constructor [typeName].
  HeimdallRule<HeimdallMember> callConstructor(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) =>
      satisfy(_memberShouldCallConstructor(typeName, resolution: resolution, fromPackage: fromPackage));

  /// Requires members not to satisfy `callConstructor`.
  HeimdallRule<HeimdallMember> notCallConstructor(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      prohibitedMemberCondition(
        'call constructor $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => _memberCallsConstructor(item, typeName, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Requires executable members to call every constructor in [typeNames].
  HeimdallRule<HeimdallMember> callAllConstructors(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _memberShouldCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call all constructors ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to call at least one constructor in [typeNames].
  HeimdallRule<HeimdallMember> callAnyConstructor(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _memberShouldCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call any constructor ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to call none of the constructors in [typeNames].
  HeimdallRule<HeimdallMember> callNoConstructors(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _memberShouldCallConstructor(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call no constructors ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _memberShouldCallConstructor(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('call constructor $typeName'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = _memberCallsConstructor(item, typeName, project, resolution: resolution, fromPackage: fromPackage)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} does not call constructor $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallMember> _memberMatchesCallConstructor(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'call constructor $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructor(item, typeName, project, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Returns `true` when [member] calls a constructor of [typeName].
bool _memberCallsConstructor(
  HeimdallMember member,
  String typeName,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return member.constructorCallWhere(project, (name) => name == typeName, resolution: resolution, fromPackage: fromPackage) != null;
}
