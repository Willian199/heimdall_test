import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/extension_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for extension owner rules.
/// `fromPackage` restricts the type in the extension's `on` clause.
extension MemberDeclaredInExtensionsPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in extensions on [extendedType].
  MemberPredicateBuilder areDeclaredInExtensions(String extendedType, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberMatchesBeDeclaredInExtensions(extendedType, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInExtensions`.
  MemberPredicateBuilder areNotDeclaredInExtensions(String extendedType, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not be declared in extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !_isDeclaredInExtension(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects members declared in extensions on every type in [extendedTypes].
  MemberPredicateBuilder areDeclaredInAllExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _memberMatchesBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extensions on all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in extensions on at least one type in [extendedTypes].
  MemberPredicateBuilder areDeclaredInAnyExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _memberMatchesBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extension on any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in extensions on none of [extendedTypes].
  MemberPredicateBuilder areDeclaredInNoExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _memberMatchesBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extensions on none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for extension owner rules.
/// `fromPackage` restricts the type in the extension's `on` clause.
extension MemberDeclaredInExtensionsShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in extensions on [extendedType].
  HeimdallRule<HeimdallMember> beDeclaredInExtensions(String extendedType, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberShouldBeDeclaredInExtensions(extendedType, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInExtensions`.
  HeimdallRule<HeimdallMember> notBeDeclaredInExtensions(
    String extendedType, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      prohibitedMemberCondition(
        'be declared in extensions on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => _isDeclaredInExtension(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Requires members to be declared in extensions on every type in [extendedTypes].
  HeimdallRule<HeimdallMember> beDeclaredInAllExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _memberShouldBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extensions on all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be declared in extensions on at least one type in [extendedTypes].
  HeimdallRule<HeimdallMember> beDeclaredInAnyExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _memberShouldBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extension on any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be declared in extensions on none of [extendedTypes].
  HeimdallRule<HeimdallMember> beDeclaredInNoExtensions(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _memberShouldBeDeclaredInExtensions(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be declared in extensions on none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _memberShouldBeDeclaredInExtensions(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return memberCondition(
    'be declared in extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _isDeclaredInExtension(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
  );
}

bool _isDeclaredInExtension(
  HeimdallMember item,
  HeimdallProject project,
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  final owner = item.owner.node;
  return owner is ExtensionDeclaration && owner.matchesExtendedType(project, extendedType, resolution: resolution, fromPackage: fromPackage);
}

HeimdallPredicate<HeimdallMember> _memberMatchesBeDeclaredInExtensions(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'be declared in extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _isDeclaredInExtension(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
  );
}
