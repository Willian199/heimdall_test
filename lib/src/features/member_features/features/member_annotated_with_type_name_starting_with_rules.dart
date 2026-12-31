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
extension MemberAnnotatedWithTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members that annotated with type name starting with [prefix].
  MemberPredicateBuilder areAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_annotatedWithTypeNameStartingWithPredicate(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areAnnotatedWithTypeNameStartingWith`.
  MemberPredicateBuilder areNotAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeAnnotatedWithTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that annotated with type name starting with every value in [prefixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members that annotated with type name starting with at least one value in [prefixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members that annotated with type name starting with none of [prefixes].
  MemberPredicateBuilder areAnnotatedWithTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to annotated with type name starting with [prefix].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_annotatedWithTypeNameStartingWithCondition(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beAnnotatedWithTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldNotBeAnnotatedWithTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to annotated with type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to annotated with type name starting with at least one value in [prefixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to annotated with type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _annotatedWithTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _annotatedWithTypeNameStartingWithCondition(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return memberCondition(
    'be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.startsWith(prefix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeAnnotatedWithTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.startsWith(prefix)),
  );
}

HeimdallPredicate<HeimdallMember> _annotatedWithTypeNameStartingWithPredicate(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any((annotation) => annotation.startsWith(prefix)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeAnnotatedWithTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .every((annotation) => !annotation.startsWith(prefix)),
  );
}
