import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';

/// Predicate-side DSL for member pattern rules.
extension MemberAnnotatedWithTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members that annotated with type name matching [pattern].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(_annotatedWithTypeNameMatchingPredicate(pattern));
  }

  /// Selects members that do not satisfy `areAnnotatedWithTypeNameMatching`.
  MemberPredicateBuilder areNotAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotBeAnnotatedWithTypeNameMatching(pattern));
  }

  /// Selects members that annotated with type name matching every value in [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_annotatedWithTypeNameMatchingPredicate),
        description: 'are annotated with type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members that annotated with type name matching at least one value in [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_annotatedWithTypeNameMatchingPredicate),
        description: 'are annotated with type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members that annotated with type name matching none of [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_annotatedWithTypeNameMatchingPredicate),
        description: 'are annotated with type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
extension MemberAnnotatedWithTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to annotated with type name matching [pattern].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(_annotatedWithTypeNameMatchingCondition(pattern));
  }

  /// Requires members not to satisfy `beAnnotatedWithTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(_memberShouldNotBeAnnotatedWithTypeNameMatching(pattern));
  }

  /// Requires members to annotated with type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_annotatedWithTypeNameMatchingCondition),
        description: 'be annotated with type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to annotated with type name matching at least one value in [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_annotatedWithTypeNameMatchingCondition),
        description: 'be annotated with type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to annotated with type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_annotatedWithTypeNameMatchingCondition),
        description: 'be annotated with type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _annotatedWithTypeNameMatchingCondition(RegExp pattern) {
  return HeimdallCondition('be annotated with type name matching ${pattern.displayPattern}', (item, project) {
    final matchingAnnotation = item.annotationNodes
        .where((annotation) => annotation.typeNames(project, item.owner.node).any(pattern.hasMatch))
        .firstOrNull;
    final passed = matchingAnnotation != null;
    final offset = matchingAnnotation?.offset ?? item.node.codeOffset;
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
              ? '${item.ownerName}.${item.name} is annotated with type name matching ${pattern.displayPattern}'
              : '${item.ownerName}.${item.name} should be annotated with type name matching ${pattern.displayPattern}',
        ),
      ],
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeAnnotatedWithTypeNameMatching(RegExp pattern) {
  return prohibitedMemberCondition(
    'be annotated with type name matching ${pattern.displayPattern}',
    (item, project) => item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).any(pattern.hasMatch),
  );
}

HeimdallPredicate<HeimdallMember> _annotatedWithTypeNameMatchingPredicate(RegExp pattern) {
  return HeimdallPredicate(
    'be annotated with type name matching ${pattern.displayPattern}',
    (item, project) => item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).any(pattern.hasMatch),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeAnnotatedWithTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'not be annotated with type name matching ${pattern.displayPattern}',
    (item, project) =>
        item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).every((annotation) => !pattern.hasMatch(annotation)),
  );
}
