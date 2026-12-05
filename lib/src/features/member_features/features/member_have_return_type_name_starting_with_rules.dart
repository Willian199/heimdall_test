import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/analysis/member_type_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberReturnTypeName(prefix, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotHaveReturnTypeNameStartingWith(prefix, strictNullability: strictNullability));
  }

  /// Selects members whose method return type name matches any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches none of [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberShouldHaveReturnTypeName(prefix, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `haveReturnTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotHaveReturnTypeNameStartingWith(prefix, strictNullability: strictNullability));
  }

  /// Requires members to have a method return type name matching any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(String prefix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'have return type name starting with $prefix',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(String prefix, {bool strictNullability = false}) {
  return HeimdallCondition('have return type name starting with $prefix', (item, project) {
    final type = item.resolvedReturnTypeName(project)?.forTypeNameComparison(strictNullability: strictNullability);
    final findings = type != null && type.startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} should have return type name starting with $prefix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'have return type name starting with $prefix',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not have return type name starting with $prefix',
    (item, project) =>
        item.resolvedReturnTypeName(project) == null ||
        !item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}
