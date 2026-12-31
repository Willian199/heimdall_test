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

/// Predicate-side DSL for member annotation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithPredicateRules on MemberPredicateBuilder {
  /// Selects members annotated with [annotation].
  MemberPredicateBuilder areAnnotatedWith(String annotation, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberAnnotatedWith(annotation, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areAnnotatedWith`.
  MemberPredicateBuilder areNotAnnotatedWith(String annotation, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not be annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.annotationNodes.any(
          (node) => node.hasTypeName(
            annotation,
            project: project,
            source: item.owner.node,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Selects members annotated with every annotation in [annotations].
  MemberPredicateBuilder areAnnotatedWithAllOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.allOf(
        annotationList.map(
          (value) => _memberAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with all of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members annotated with at least one annotation in [annotations].
  MemberPredicateBuilder areAnnotatedWithAnyOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.anyOf(
        annotationList.map(
          (value) => _memberAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with any of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members annotated with none of [annotations].
  MemberPredicateBuilder areAnnotatedWithNoneOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.noneOf(
        annotationList.map(
          (value) => _memberAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with none of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member annotation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithShouldRules on MemberShouldBuilder {
  /// Requires members to be annotated with [annotation].
  HeimdallRule<HeimdallMember> beAnnotatedWith(String annotation, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberShouldBeAnnotatedWith(annotation, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beAnnotatedWith`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWith(
    String annotation, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      prohibitedMemberCondition(
        'be annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => item.annotationNodes.any(
          (node) => node.hasTypeName(
            annotation,
            project: project,
            source: item.owner.node,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Requires members to be annotated with every annotation in [annotations].
  HeimdallRule<HeimdallMember> beAnnotatedWithAllOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.allOf(
        annotationList.map(
          (value) => _memberShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with all of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be annotated with at least one annotation in [annotations].
  HeimdallRule<HeimdallMember> beAnnotatedWithAnyOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.anyOf(
        annotationList.map(
          (value) => _memberShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with any of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be annotated with none of [annotations].
  HeimdallRule<HeimdallMember> beAnnotatedWithNoneOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.noneOf(
        annotationList.map(
          (value) => _memberShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with none of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberAnnotatedWith(
  String annotation, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes.any(
      (node) => node.hasTypeName(
        annotation,
        project: project,
        source: item.owner.node,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldBeAnnotatedWith(
  String annotation, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return memberCondition(
    'be annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes.any(
      (node) => node.hasTypeName(
        annotation,
        project: project,
        source: item.owner.node,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    ),
  );
}
