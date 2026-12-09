import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/calls/class_member_extension.dart';

/// Predicate-side DSL for member pattern rules.
extension MemberCallConstructorTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members that call constructor type name matching [pattern].
  MemberPredicateBuilder callConstructorTypeNameMatching(RegExp pattern) {
    return satisfy(_callConstructorTypeNameMatchingPredicate(pattern));
  }

  /// Selects members that do not satisfy `callConstructorTypeNameMatching`.
  MemberPredicateBuilder notCallConstructorTypeNameMatching(RegExp pattern) {
    return satisfy(
      HeimdallPredicate(
        'not call constructor type name matching ${pattern.displayPattern}',
        (item, project) => !_memberCallsConstructorTypeName(item, pattern, project),
      ),
    );
  }

  /// Selects members that call constructor type name matching every value in [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_callConstructorTypeNameMatchingPredicate),
        description: 'call constructor type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members that call constructor type name matching at least one value in [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_callConstructorTypeNameMatchingPredicate),
        description: 'call constructor type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members that call constructor type name matching none of [patterns].
  MemberPredicateBuilder callConstructorTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_callConstructorTypeNameMatchingPredicate),
        description: 'call constructor type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
extension MemberCallConstructorTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to call constructor type name matching [pattern].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatching(RegExp pattern) {
    return satisfy(_callConstructorTypeNameMatchingCondition(pattern));
  }

  /// Requires members not to satisfy `callConstructorTypeNameMatching`.
  HeimdallRule<HeimdallMember> notCallConstructorTypeNameMatching(RegExp pattern) {
    return satisfy(
      prohibitedMemberCondition(
        'call constructor type name matching ${pattern.displayPattern}',
        (item, project) => _memberCallsConstructorTypeName(item, pattern, project),
      ),
    );
  }

  /// Requires members to call constructor type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_callConstructorTypeNameMatchingCondition),
        description: 'call constructor type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to call constructor type name matching at least one value in [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_callConstructorTypeNameMatchingCondition),
        description: 'call constructor type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to call constructor type name matching none of [patterns].
  HeimdallRule<HeimdallMember> callConstructorTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_callConstructorTypeNameMatchingCondition),
        description: 'call constructor type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _callConstructorTypeNameMatchingCondition(RegExp pattern) {
  return HeimdallCondition('call constructor type name matching ${pattern.displayPattern}', (item, project) {
    final call = item.node.constructorCallWhere(project, (typeName) => pattern.hasMatch(typeName));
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
              ? '${item.ownerName}.${item.name} calls constructor type name matching ${pattern.displayPattern}'
              : '${item.ownerName}.${item.name} should call constructor type name matching ${pattern.displayPattern}',
        ),
      ],
    );
  });
}

bool _memberCallsConstructorTypeName(HeimdallMember item, RegExp pattern, HeimdallProject project) {
  return item.node.hasConstructorCallWhere(project, (typeName) => pattern.hasMatch(typeName));
}

HeimdallPredicate<HeimdallMember> _callConstructorTypeNameMatchingPredicate(RegExp pattern) {
  return HeimdallPredicate(
    'call constructor type name matching ${pattern.displayPattern}',
    (item, project) => _memberCallsConstructorTypeName(item, pattern, project),
  );
}
