import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects files by parameter type, including top-level functions and closures.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileReceiveParameterTypeNamePredicateRules on FilePredicateBuilder {
  /// Selects parameter types matching [typeName]. Include generic arguments to check them, or use a bare type name.
  FilePredicateBuilder receiveParameterTypeName(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) => satisfy(
    parameterTypeNamePredicate<HeimdallSourceFile>(
      typeName,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects files without a matching parameter.
  FilePredicateBuilder notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNamePredicate<HeimdallSourceFile>(
      typeName,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects files receiving at least one of [typeNames].
  FilePredicateBuilder receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects files receiving every type in [typeNames].
  FilePredicateBuilder receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects files receiving none of [typeNames].
  FilePredicateBuilder receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}

/// Validates parameter types across files, retaining each parameter's location.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileReceiveParameterTypeNameShouldRules on FileShouldBuilder {
  /// Requires a matching parameter type. A bare name matches any type arguments.
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNameCondition<HeimdallSourceFile>(typeName, resolution: resolution, fromPackage: fromPackage),
  );

  /// Prohibits matching parameter types.
  HeimdallRule<HeimdallSourceFile> notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNameCondition<HeimdallSourceFile>(
      typeName,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Requires at least one of [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Requires every type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Prohibits all types in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallSourceFile>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}
