import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects classes by the parameter types inside their declarations.
extension ClassReceiveParameterTypeNamePredicateRules on ClassPredicateBuilder {
  /// Selects parameter types matching [typeName], ignoring nullable suffixes by
  /// default. Include generic arguments to check them, or use a bare type name.
  ClassPredicateBuilder receiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNamePredicate<HeimdallDeclaration>(typeName, strictNullability: strictNullability));

  /// Selects classes without a matching parameter. Set [strictNullability] to true
  /// to consider nullable suffixes throughout the type.
  ClassPredicateBuilder notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNamePredicate<HeimdallDeclaration>(typeName, strictNullability: strictNullability, prohibited: true));

  /// Selects classes receiving at least one of [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNamePredicate<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );

  /// Selects classes receiving every type in [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNamePredicate<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );

  /// Selects classes receiving none of [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNamePredicate<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );
}

/// Validates parameter types across classes, retaining each parameter's location.
extension ClassReceiveParameterTypeNameShouldRules on ClassShouldBuilder {
  /// Requires a matching parameter type. Use a bare name for any parametrization;
  /// [strictNullability] defaults to false at every nesting level.
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNameCondition<HeimdallDeclaration>(typeName, strictNullability: strictNullability));

  /// Prohibits matching parameter types, including nullable and generic uses by
  /// default. Set [strictNullability] to true to include nullable suffixes.
  HeimdallRule<HeimdallDeclaration> notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNameCondition<HeimdallDeclaration>(typeName, strictNullability: strictNullability, prohibited: true));

  /// Requires at least one of [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNameCondition<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );

  /// Requires every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNameCondition<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );

  /// Prohibits all types in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterTypeNameCondition<HeimdallDeclaration>(type, strictNullability: strictNullability)),
    ),
  );
}
