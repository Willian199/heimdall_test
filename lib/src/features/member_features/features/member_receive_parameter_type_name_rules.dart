import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for executable parameter type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNamePredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive parameter type name [typeName].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_receivesType(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `receiveParameterTypeName`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      negativeMemberPredicate(_receivesType(typeName, resolution: resolution, fromPackage: fromPackage)),
    );
  }

  /// Selects executable members that receive parameter type name every value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((name) => _receivesType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive all parameter type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive parameter type name at least one value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((name) => _receivesType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive any parameter type name ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive none of the parameter type names in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((name) => _receivesType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive no parameter type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for executable parameter type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive parameter type name [typeName].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_requiresType(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `receiveParameterTypeName`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_requiresType(typeName, prohibited: true, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires executable members to receive parameter type name every value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((name) => _requiresType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive all parameter type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive parameter type name at least one value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((name) => _requiresType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive any parameter type name ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive none of the parameter type names in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((name) => _requiresType(name, resolution: resolution, fromPackage: fromPackage)),
        description: 'receive no parameter type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _receivesType(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) => HeimdallPredicate(
  'receive parameter type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
    project,
    (actual) => ParameterTypeProcessor.parameterTypeNameMatches(actual, typeName),
    model: item,
    resolution: resolution,
    fromPackage: fromPackage,
  ),
);

HeimdallCondition<HeimdallMember> _requiresType(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _receivesType(typeName, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
