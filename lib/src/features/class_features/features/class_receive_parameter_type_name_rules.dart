import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects classes by the parameter types inside their declarations.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReceiveParameterTypeNamePredicateRules on ClassPredicateBuilder {
  /// Selects parameter types matching [typeName]. Include generic arguments to check them, or use a bare type name.
  ClassPredicateBuilder receiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNamePredicate<HeimdallDeclaration>(typeName, resolution: resolution, fromPackage: fromPackage),
  );

  /// Selects classes without a matching parameter.
  ClassPredicateBuilder notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNamePredicate<HeimdallDeclaration>(
      typeName,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects classes receiving at least one of [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects classes receiving every type in [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects classes receiving none of [typeNames].
  ClassPredicateBuilder receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNamePredicate<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}

/// Validates parameter types across classes, retaining each parameter's location.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReceiveParameterTypeNameShouldRules on ClassShouldBuilder {
  /// Requires a matching parameter type. A bare name matches any type arguments.
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNameCondition<HeimdallDeclaration>(typeName, resolution: resolution, fromPackage: fromPackage),
  );

  /// Prohibits matching parameter types.
  HeimdallRule<HeimdallDeclaration> notReceiveParameterTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    parameterTypeNameCondition<HeimdallDeclaration>(
      typeName,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Requires at least one of [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Requires every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Prohibits all types in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterTypeNameNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterTypeNameCondition<HeimdallDeclaration>(
              type,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}
