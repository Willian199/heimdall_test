import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for member pattern rules.
extension MemberAnnotatedWithTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members that annotated with type name ending with [suffix].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_annotatedWithTypeNameEndingWithPredicate(suffix));
  }

  /// Selects members that do not satisfy `areAnnotatedWithTypeNameEndingWith`.
  MemberPredicateBuilder areNotAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_memberDoesNotBeAnnotatedWithTypeNameEndingWith(suffix));
  }

  /// Selects members that annotated with type name ending with every value in [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_annotatedWithTypeNameEndingWithPredicate),
        description: 'are annotated with type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members that annotated with type name ending with at least one value in [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_annotatedWithTypeNameEndingWithPredicate),
        description: 'are annotated with type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members that annotated with type name ending with none of [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_annotatedWithTypeNameEndingWithPredicate),
        description: 'are annotated with type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
extension MemberAnnotatedWithTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to annotated with type name ending with [suffix].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_annotatedWithTypeNameEndingWithCondition(suffix));
  }

  /// Requires members not to satisfy `beAnnotatedWithTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_memberShouldNotBeAnnotatedWithTypeNameEndingWith(suffix));
  }

  /// Requires members to annotated with type name ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_annotatedWithTypeNameEndingWithCondition),
        description: 'be annotated with type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to annotated with type name ending with at least one value in [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_annotatedWithTypeNameEndingWithCondition),
        description: 'be annotated with type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires members to annotated with type name ending with none of [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_annotatedWithTypeNameEndingWithCondition),
        description: 'be annotated with type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _annotatedWithTypeNameEndingWithCondition(String suffix) {
  return memberCondition(
    'be annotated with type name ending with $suffix',
    (item, project) =>
        item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeAnnotatedWithTypeNameEndingWith(String suffix) {
  return prohibitedMemberCondition(
    'be annotated with type name ending with $suffix',
    (item, project) =>
        item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallPredicate<HeimdallMember> _annotatedWithTypeNameEndingWithPredicate(String suffix) {
  return HeimdallPredicate(
    'be annotated with type name ending with $suffix',
    (item, project) =>
        item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeAnnotatedWithTypeNameEndingWith(String suffix) {
  return HeimdallPredicate(
    'not be annotated with type name ending with $suffix',
    (item, project) =>
        item.annotationNodes.expand((node) => node.typeNames(project, item.owner.node)).every((annotation) => !annotation.endsWith(suffix)),
  );
}
