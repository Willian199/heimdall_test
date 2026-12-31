import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects files by parameter type, including top-level functions and closures.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileReceiveParameterAssignableToPredicateRules on FilePredicateBuilder {
  /// Selects parameters assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  FilePredicateBuilder receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToPredicate<HeimdallSourceFile>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects files without a parameter assignable to [typeName].
  FilePredicateBuilder notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToPredicate<HeimdallSourceFile>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Selects files receiving a parameter assignable to at least one of [typeNames].
  FilePredicateBuilder receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects files receiving parameters assignable to every type in [typeNames].
  FilePredicateBuilder receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Selects files receiving no parameter assignable to any of [typeNames].
  FilePredicateBuilder receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToPredicate<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}

/// Validates parameter types across files, retaining each parameter's location.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileReceiveParameterAssignableToShouldRules on FileShouldBuilder {
  /// Requires a parameter assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToCondition<HeimdallSourceFile>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Prohibits parameters assignable to [typeName].
  HeimdallRule<HeimdallSourceFile> notReceiveParameterAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    parameterAssignableToCondition<HeimdallSourceFile>(
      typeName,
      allowDynamicDowncast: allowDynamicDowncast,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Requires a parameter assignable to at least one of [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Requires parameters assignable to every type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );

  /// Prohibits parameters assignable to any type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map(
            (type) => parameterAssignableToCondition<HeimdallSourceFile>(
              type,
              allowDynamicDowncast: allowDynamicDowncast,
              resolution: resolution,
              fromPackage: fromPackage,
            ),
          ),
    ),
  );
}
