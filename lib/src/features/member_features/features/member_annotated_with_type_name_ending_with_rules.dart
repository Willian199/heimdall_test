import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members that annotated with type name ending with [suffix].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_annotatedWithTypeNameEndingWithPredicate(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areAnnotatedWithTypeNameEndingWith`.
  MemberPredicateBuilder areNotAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeAnnotatedWithTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that annotated with type name ending with every value in [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that annotated with type name ending with at least one value in [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that annotated with type name ending with none of [suffixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to annotated with type name ending with [suffix].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_annotatedWithTypeNameEndingWithCondition(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beAnnotatedWithTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldNotBeAnnotatedWithTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to annotated with type name ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to annotated with type name ending with at least one value in [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to annotated with type name ending with none of [suffixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _annotatedWithTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _annotatedWithTypeNameEndingWithCondition(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return memberCondition(
    'be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeAnnotatedWithTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallPredicate<HeimdallMember> _annotatedWithTypeNameEndingWithPredicate(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.endsWith(suffix)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeAnnotatedWithTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .every((annotation) => !annotation.endsWith(suffix)),
  );
}
