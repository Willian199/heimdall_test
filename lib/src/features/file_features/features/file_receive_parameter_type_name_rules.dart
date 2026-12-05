import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects files by parameter type, including top-level functions and closures.
extension FileReceiveParameterTypeNamePredicateRules on FilePredicateBuilder {
  /// Selects parameter types matching [typeName], ignoring nullable suffixes by
  /// default. Include generic arguments to check them, or use a bare type name.
  FilePredicateBuilder receiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNamePredicate<HeimdallSourceFile>(typeName, strictNullability: strictNullability));

  /// Selects files without a matching parameter. Set [strictNullability] to true
  /// to consider nullable suffixes throughout the type.
  FilePredicateBuilder notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNamePredicate<HeimdallSourceFile>(typeName, strictNullability: strictNullability, prohibited: true));

  /// Selects files receiving at least one of [typeNames].
  FilePredicateBuilder receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNamePredicate<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );

  /// Selects files receiving every type in [typeNames].
  FilePredicateBuilder receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.allOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNamePredicate<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );

  /// Selects files receiving none of [typeNames].
  FilePredicateBuilder receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNamePredicate<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );
}

/// Validates parameter types across files, retaining each parameter's location.
extension FileReceiveParameterTypeNameShouldRules on FileShouldBuilder {
  /// Requires a matching parameter type. Use a bare name for any parametrization;
  /// [strictNullability] defaults to false at every nesting level.
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNameCondition<HeimdallSourceFile>(typeName, strictNullability: strictNullability));

  /// Prohibits matching parameter types, including nullable and generic uses by
  /// default. Set [strictNullability] to true to include nullable suffixes.
  HeimdallRule<HeimdallSourceFile> notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) =>
      satisfy(parameterTypeNameCondition<HeimdallSourceFile>(typeName, strictNullability: strictNullability, prohibited: true));

  /// Requires at least one of [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.anyOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNameCondition<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );

  /// Requires every type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.allOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNameCondition<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );

  /// Prohibits all types in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) => satisfy(
    HeimdallCondition.noneOf(
      typeNames.toNonEmptyList('typeNames').map((type) => parameterTypeNameCondition<HeimdallSourceFile>(type, strictNullability: strictNullability)),
    ),
  );
}
