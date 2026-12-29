import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects classes by the parameter types inside their declarations.
extension ClassReceiveParameterAssignableToPredicateRules on ClassPredicateBuilder {
  /// Selects parameters assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  ClassPredicateBuilder receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToPredicate<HeimdallDeclaration>(typeName, allowDynamicDowncast: allowDynamicDowncast));

  /// Selects classes without a parameter assignable to [typeName].
  ClassPredicateBuilder notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToPredicate<HeimdallDeclaration>(typeName, allowDynamicDowncast: allowDynamicDowncast, prohibited: true));

  /// Selects classes receiving a parameter assignable to at least one of [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Selects classes receiving parameters assignable to every type in [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Selects classes receiving no parameter assignable to any of [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );
}

/// Validates parameter types across classes, retaining each parameter's location.
extension ClassReceiveParameterAssignableToShouldRules on ClassShouldBuilder {
  /// Requires a parameter assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToCondition<HeimdallDeclaration>(typeName, allowDynamicDowncast: allowDynamicDowncast));

  /// Prohibits parameters assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToCondition<HeimdallDeclaration>(typeName, allowDynamicDowncast: allowDynamicDowncast, prohibited: true));

  /// Requires a parameter assignable to at least one of [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Requires parameters assignable to every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Prohibits parameters assignable to any type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallDeclaration>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );
}
