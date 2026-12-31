import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members that call constructor type name matching [pattern].
  MemberPredicateBuilder callConstructorTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_callConstructorTypeNameMatchingPredicate(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `callConstructorTypeNameMatching`.
  MemberPredicateBuilder notCallConstructorTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      HeimdallPredicate(
        'not call constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !_memberCallsConstructorTypeName(item, pattern, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects members that call constructor type name matching every value in [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _callConstructorTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members that call constructor type name matching at least one value in [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _callConstructorTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members that call constructor type name matching none of [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _callConstructorTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to call constructor type name matching [pattern].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_callConstructorTypeNameMatchingCondition(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `callConstructorTypeNameMatching`.
  HeimdallRule<HeimdallMember> notCallConstructorTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      prohibitedMemberCondition(
        'call constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => _memberCallsConstructorTypeName(item, pattern, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Requires members to call constructor type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _callConstructorTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to call constructor type name matching at least one value in [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _callConstructorTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to call constructor type name matching none of [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _callConstructorTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _callConstructorTypeNameMatchingCondition(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('call constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final call = item.constructorCallWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage);
    final passed = call != null;
    final offset = switch (call) {
      InstanceCreationExpression(:final constructorName) => constructorName.type.offset,
      MethodInvocation(:final methodName) => methodName.offset,
      _ => item.node.codeOffset,
    };
    final location = item.sourceLocationAt(offset);
    return HeimdallFindings(
      subject: item,
      passed: passed,
      findings: [
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: passed
              ? '${item.ownerName}.${item.name} calls constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(
                  fromPackage,
                  resolution: resolution,
                )
              : '${item.ownerName}.${item.name} should call constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(
                  fromPackage,
                  resolution: resolution,
                ),
        ),
      ],
    );
  });
}

bool _memberCallsConstructorTypeName(
  HeimdallMember item,
  RegExp pattern,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.constructorCallWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage) != null;
}

HeimdallPredicate<HeimdallMember> _callConstructorTypeNameMatchingPredicate(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'call constructor type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, pattern, project, resolution: resolution, fromPackage: fromPackage),
  );
}
