import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/analysis/member_type_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberReturnTypeName(pattern, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotHaveReturnTypeNameMatching(pattern, strictNullability: strictNullability));
  }

  /// Selects members whose method return type name matches any value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches none of [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberShouldHaveReturnTypeName(pattern, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `haveReturnTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotHaveReturnTypeNameMatching(pattern, strictNullability: strictNullability));
  }

  /// Requires members to have a method return type name matching any value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(RegExp pattern, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'have return type name matching ${pattern.displayPattern}',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        pattern.hasMatch(item.resolvedReturnTypeName(project)!.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(RegExp pattern, {bool strictNullability = false}) {
  return HeimdallCondition('have return type name matching ${pattern.displayPattern}', (item, project) {
    final type = item.resolvedReturnTypeName(project)?.forTypeNameComparison(strictNullability: strictNullability);
    final matches = type != null && pattern.hasMatch(type);
    final location = item.location;
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          column: location.columnNumber,
          message: '${item.ownerName}.${item.name} has return type name matching ${pattern.displayPattern}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.ownerName}.${item.name} should have return type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'have return type name matching ${pattern.displayPattern}',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        pattern.hasMatch(item.resolvedReturnTypeName(project)!.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not have return type name matching ${pattern.displayPattern}',
    (item, project) =>
        item.resolvedReturnTypeName(project) == null ||
        !pattern.hasMatch(item.resolvedReturnTypeName(project)!.forTypeNameComparison(strictNullability: strictNullability)),
  );
}
