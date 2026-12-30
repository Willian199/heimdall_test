import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects classes by the parameter types inside their declarations.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReceiveParameterAssignableToPredicateRules on ClassPredicateBuilder {
  /// Selects parameters assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  ClassPredicateBuilder receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToPredicate<HeimdallDeclaration>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects classes without a parameter assignable to [typeName].
  ClassPredicateBuilder notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToPredicate<HeimdallDeclaration>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects classes receiving a parameter assignable to at least one of [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects classes receiving parameters assignable to every type in [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects classes receiving no parameter assignable to any of [typeNames].
  ClassPredicateBuilder receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}

/// Validates parameter types across classes, retaining each parameter's location.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassReceiveParameterAssignableToShouldRules on ClassShouldBuilder {
  /// Requires a parameter assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToCondition<HeimdallDeclaration>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Prohibits parameters assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToCondition<HeimdallDeclaration>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Requires a parameter assignable to at least one of [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Requires parameters assignable to every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Prohibits parameters assignable to any type in [typeNames].
  HeimdallRule<HeimdallDeclaration> receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallDeclaration>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}
