import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members that annotated with type name matching [pattern].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_annotatedWithTypeNameMatchingPredicate(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areAnnotatedWithTypeNameMatching`.
  MemberPredicateBuilder areNotAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeAnnotatedWithTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that annotated with type name matching every value in [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that annotated with type name matching at least one value in [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that annotated with type name matching none of [patterns].
  MemberPredicateBuilder areAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberAnnotatedWithTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to annotated with type name matching [pattern].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_annotatedWithTypeNameMatchingCondition(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beAnnotatedWithTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldNotBeAnnotatedWithTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to annotated with type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to annotated with type name matching at least one value in [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to annotated with type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _annotatedWithTypeNameMatchingCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _annotatedWithTypeNameMatchingCondition(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final matchingAnnotation = item.annotationNodes
        .where((annotation) => annotation.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage).any(pattern.hasMatch))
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
              ? '${item.ownerName}.${item.name} is annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(
                  fromPackage,
                  resolution: resolution,
                )
              : '${item.ownerName}.${item.name} should be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(
                  fromPackage,
                  resolution: resolution,
                ),
        ),
      ],
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeAnnotatedWithTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any(pattern.hasMatch),
  );
}

HeimdallPredicate<HeimdallMember> _annotatedWithTypeNameMatchingPredicate(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .any(pattern.hasMatch),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeAnnotatedWithTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.owner.node, resolution: resolution, fromPackage: fromPackage))
        .every((annotation) => !pattern.hasMatch(annotation)),
  );
}
