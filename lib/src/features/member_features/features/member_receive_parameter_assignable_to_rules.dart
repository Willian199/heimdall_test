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

/// Dynamic values permit checked downcasts by default. Set
/// allowDynamicDowncast: false to require static compatibility instead.
/// Predicate-side DSL for executable parameter assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterAssignableToPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter assignable to [typeName].
  MemberPredicateBuilder receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberReceivesParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members that do not satisfy `receiveParameterAssignableTo`.
  MemberPredicateBuilder notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      negativeMemberPredicate(
        _memberReceivesParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects executable members that receive a parameter assignable to at least one value in [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberReceivesParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive parameters assignable to every value in [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberReceivesParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive no parameter assignable to [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberReceivesParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for executable parameter assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterAssignableToShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter assignable to [typeName].
  HeimdallRule<HeimdallMember> receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldReceiveParameterAssignableTo(
        typeName,
        allowDynamicDowncast: allowDynamicDowncast,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `receiveParameterAssignableTo`.
  HeimdallRule<HeimdallMember> notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldReceiveParameterAssignableTo(
        typeName,
        allowDynamicDowncast: allowDynamicDowncast,
        prohibited: true,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires executable members to receive a parameter assignable to at least one value in [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive parameters assignable to every value in [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive no parameter assignable to [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive parameter assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReceivesParameterAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return HeimdallPredicate(
    'receive parameter assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.node.receivesParameterAssignableTo(
      project,
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      model: item,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterAssignableTo(
  String typeName, {
  required bool allowDynamicDowncast,
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _memberReceivesParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
