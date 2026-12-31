import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/syntax_condition.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side call constructor rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileCallConstructorWithArgumentsPredicateRules on FilePredicateBuilder {
  /// Matches the specified syntax.
  FilePredicateBuilder callConstructorWithArguments(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) => satisfy(
    _matches(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Rejects the specified syntax.
  FilePredicateBuilder notCallConstructorWithArguments(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) => satisfy(
    _matches(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Matches all of [typeNames], using the same argument filters.
  FilePredicateBuilder callAllConstructorsWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        values.map(
          (typeName) => _matches(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Matches any of [typeNames], using the same argument filters.
  FilePredicateBuilder callAnyConstructorWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        values.map(
          (typeName) => _matches(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Matches none of [typeNames], using the same argument filters.
  FilePredicateBuilder callNoConstructorsWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        values.map(
          (typeName) => _matches(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }
}

/// Should-side call constructor rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileCallConstructorWithArgumentsShouldRules on FileShouldBuilder {
  /// Matches the specified syntax.
  HeimdallRule<HeimdallSourceFile> callConstructorWithArguments(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) => satisfy(
    _requires(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Rejects the specified syntax.
  HeimdallRule<HeimdallSourceFile> notCallConstructorWithArguments(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) => satisfy(
    _requires(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      prohibited: true,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );

  /// Matches all of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callAllConstructorsWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        values.map(
          (typeName) => _requires(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Matches any of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callAnyConstructorWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        values.map(
          (typeName) => _requires(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Matches none of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callNoConstructorsWithArguments(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    final values = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        values.map(
          (typeName) => _requires(
            typeName,
            constructorName: constructorName,
            namedArguments: namedArguments,
            positionalArguments: positionalArguments,
            exactArguments: exactArguments,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallSourceFile> _matches(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
  String constructorName = '',
  Map<String, String> namedArguments = const {},
  List<String>? positionalArguments,
  bool exactArguments = false,
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.invocationMatcher(
    typeName,
    constructor: true,
    constructorName: constructorName,
    namedArguments: namedArguments,
    positionalArguments: positionalArguments,
    exactArguments: exactArguments,
    resolution: resolution,
    fromPackage: fromPackage,
  );
  return HeimdallPredicate(
    '${prohibited ? 'not ' : ''}call constructor $typeName.$constructorName with arguments $positionalArguments $namedArguments (exact: $exactArguments)'
        .withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) =>
        prohibited ? !ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match) : ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match),
  );
}

HeimdallCondition<HeimdallSourceFile> _requires(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
  String constructorName = '',
  Map<String, String> namedArguments = const {},
  List<String>? positionalArguments,
  bool exactArguments = false,
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.invocationMatcher(
    typeName,
    constructor: true,
    constructorName: constructorName,
    namedArguments: namedArguments,
    positionalArguments: positionalArguments,
    exactArguments: exactArguments,
    resolution: resolution,
    fromPackage: fromPackage,
  );
  return syntaxCondition(
    '${prohibited ? 'not ' : ''}call constructor $typeName.$constructorName with arguments $positionalArguments $namedArguments (exact: $exactArguments)'
        .withPackageOrigin(fromPackage, resolution: resolution),
    match,
    prohibited: prohibited,
  );
}
