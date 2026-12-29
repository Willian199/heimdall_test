import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/syntax_condition.dart';

/// Predicate-side call constructor rules.
extension FileCallConstructorWithArgumentsPredicateRules on FilePredicateBuilder {
  /// Matches the specified syntax.
  FilePredicateBuilder callConstructorWithArguments(
    String typeName, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
  }) => satisfy(
    _matches(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      strictNullability: strictNullability,
    ),
  );

  /// Rejects the specified syntax.
  FilePredicateBuilder notCallConstructorWithArguments(
    String typeName, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
  }) => satisfy(
    _matches(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      strictNullability: strictNullability,
      prohibited: true,
    ),
  );

  /// Matches all of [typeNames], using the same argument filters.
  FilePredicateBuilder callAllConstructorsWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }

  /// Matches any of [typeNames], using the same argument filters.
  FilePredicateBuilder callAnyConstructorWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }

  /// Matches none of [typeNames], using the same argument filters.
  FilePredicateBuilder callNoConstructorsWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }
}

/// Should-side call constructor rules.
extension FileCallConstructorWithArgumentsShouldRules on FileShouldBuilder {
  /// Matches the specified syntax.
  HeimdallRule<HeimdallSourceFile> callConstructorWithArguments(
    String typeName, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
  }) => satisfy(
    _requires(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      strictNullability: strictNullability,
    ),
  );

  /// Rejects the specified syntax.
  HeimdallRule<HeimdallSourceFile> notCallConstructorWithArguments(
    String typeName, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
  }) => satisfy(
    _requires(
      typeName,
      constructorName: constructorName,
      namedArguments: namedArguments,
      positionalArguments: positionalArguments,
      exactArguments: exactArguments,
      strictNullability: strictNullability,
      prohibited: true,
    ),
  );

  /// Matches all of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callAllConstructorsWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }

  /// Matches any of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callAnyConstructorWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }

  /// Matches none of [typeNames], using the same argument filters.
  HeimdallRule<HeimdallSourceFile> callNoConstructorsWithArguments(
    Iterable<String> typeNames, {
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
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
            strictNullability: strictNullability,
          ),
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallSourceFile> _matches(
  String typeName, {
  String constructorName = '',
  Map<String, String> namedArguments = const {},
  List<String>? positionalArguments,
  bool exactArguments = false,
  bool strictNullability = false,
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.invocationMatcher(
    typeName,
    constructor: true,
    constructorName: constructorName,
    namedArguments: namedArguments,
    positionalArguments: positionalArguments,
    exactArguments: exactArguments,
    strictNullability: strictNullability,
  );
  return HeimdallPredicate(
    '${prohibited ? 'not ' : ''}call constructor $typeName.$constructorName with arguments $positionalArguments $namedArguments (exact: $exactArguments)',
    (item, project) =>
        prohibited ? !ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match) : ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match),
  );
}

HeimdallCondition<HeimdallSourceFile> _requires(
  String typeName, {
  String constructorName = '',
  Map<String, String> namedArguments = const {},
  List<String>? positionalArguments,
  bool exactArguments = false,
  bool strictNullability = false,
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.invocationMatcher(
    typeName,
    constructor: true,
    constructorName: constructorName,
    namedArguments: namedArguments,
    positionalArguments: positionalArguments,
    exactArguments: exactArguments,
    strictNullability: strictNullability,
  );
  return syntaxCondition(
    '${prohibited ? 'not ' : ''}call constructor $typeName.$constructorName with arguments $positionalArguments $namedArguments (exact: $exactArguments)',
    match,
    prohibited: prohibited,
  );
}
