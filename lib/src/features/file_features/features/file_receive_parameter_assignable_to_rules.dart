import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/parameter_type_name_rules.dart';

/// Selects files by parameter type, including top-level functions and closures.
extension FileReceiveParameterAssignableToPredicateRules on FilePredicateBuilder {
  /// Selects parameters assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  FilePredicateBuilder receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToPredicate<HeimdallSourceFile>(typeName, allowDynamicDowncast: allowDynamicDowncast));

  /// Selects files without a parameter assignable to [typeName].
  FilePredicateBuilder notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToPredicate<HeimdallSourceFile>(typeName, allowDynamicDowncast: allowDynamicDowncast, prohibited: true));

  /// Selects files receiving a parameter assignable to at least one of [typeNames].
  FilePredicateBuilder receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Selects files receiving parameters assignable to every type in [typeNames].
  FilePredicateBuilder receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Selects files receiving no parameter assignable to any of [typeNames].
  FilePredicateBuilder receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallPredicate.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToPredicate<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );
}

/// Validates parameter types across files, retaining each parameter's location.
extension FileReceiveParameterAssignableToShouldRules on FileShouldBuilder {
  /// Requires a parameter assignable to [typeName]. Disable [allowDynamicDowncast] for static compatibility.
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToCondition<HeimdallSourceFile>(typeName, allowDynamicDowncast: allowDynamicDowncast));

  /// Prohibits parameters assignable to [typeName].
  HeimdallRule<HeimdallSourceFile> notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) =>
      satisfy(parameterAssignableToCondition<HeimdallSourceFile>(typeName, allowDynamicDowncast: allowDynamicDowncast, prohibited: true));

  /// Requires a parameter assignable to at least one of [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.anyOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Requires parameters assignable to every type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.allOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );

  /// Prohibits parameters assignable to any type in [typeNames].
  HeimdallRule<HeimdallSourceFile> receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) => satisfy(
    HeimdallCondition.noneOf(
      typeNames
          .toNonEmptyList('typeNames')
          .map((type) => parameterAssignableToCondition<HeimdallSourceFile>(type, allowDynamicDowncast: allowDynamicDowncast)),
    ),
  );
}
