import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/analysis/member_type_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberReturnTypeName(suffix, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotHaveReturnTypeNameEndingWith(suffix, strictNullability: strictNullability));
  }

  /// Selects members whose method return type name matches any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose method return type name matches none of [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveReturnTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
extension MemberHaveReturnTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberShouldHaveReturnTypeName(suffix, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `haveReturnTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotHaveReturnTypeNameEndingWith(suffix, strictNullability: strictNullability));
  }

  /// Requires members to have a method return type name matching any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldHaveReturnTypeName(value, strictNullability: strictNullability)),
        description: 'have return type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(String suffix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'have return type name ending with $suffix',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(String suffix, {bool strictNullability = false}) {
  return HeimdallCondition('have return type name ending with $suffix', (item, project) {
    final type = item.resolvedReturnTypeName(project)?.forTypeNameComparison(strictNullability: strictNullability);
    final findings = type != null && type.endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} should have return type name ending with $suffix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'have return type name ending with $suffix',
    (item, project) =>
        item.resolvedReturnTypeName(project) != null &&
        item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not have return type name ending with $suffix',
    (item, project) =>
        item.resolvedReturnTypeName(project) == null ||
        !item
            .resolvedReturnTypeName(project)!
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
  );
}
