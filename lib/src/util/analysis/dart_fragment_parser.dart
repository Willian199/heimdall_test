// Analyzer's public utility parses compilation units only. Keep its direct
// fragment entry points isolated here and validate against analyzer 13 and 14.
// ignore_for_file: implementation_imports

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/listener.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:analyzer/src/dart/analysis/experiments.dart' show ExperimentStatus;
import 'package:analyzer/src/dart/scanner/scanner.dart';
import 'package:analyzer/src/generated/parser.dart';
import 'package:analyzer/src/string_source.dart';

/// Parses standalone DSL fragments without manufacturing surrounding Dart code.
abstract final class DartFragmentParser {
  static final _features = FeatureSet.latestLanguageVersion();
  static final _languageVersion = LibraryLanguageVersion(package: ExperimentStatus.currentVersion, override: null);
  static final _typeAnnotations = <String, TypeAnnotation?>{};

  /// Returns the expression only when the complete fragment is syntactically valid.
  static AstNode? expression(String source) => _parse(source, type: false);

  /// Returns the annotation only when the complete fragment is a valid type.
  static TypeAnnotation? typeAnnotation(String source) {
    if (_typeAnnotations.containsKey(source)) {
      return _typeAnnotations[source];
    }
    final annotation = _parse(source, type: true) as TypeAnnotation?;
    // Bound both the number and size of retained queries. No source declarations
    // or project scopes are retained in this syntax-only cache.
    if (source.length <= 4096) {
      if (_typeAnnotations.length == 128) {
        _typeAnnotations.remove(_typeAnnotations.keys.first);
      }
      _typeAnnotations[source] = annotation;
    }
    return annotation;
  }

  static AstNode? _parse(String source, {required bool type}) {
    final diagnostics = BooleanDiagnosticListener();
    final reporter = DiagnosticReporter(diagnostics, StringSource(source, null));
    // Analyzer 14.7 changed Scanner's constructor from positional to named.
    // Dispatch on its typed tear-off to support the declared analyzer range.
    const Object constructor = Scanner.new;
    final Scanner scanner;
    var scannerError = false;
    if (constructor is Scanner Function(String, DiagnosticReporter)) {
      scanner = constructor(source, reporter);
    } else if (constructor is Scanner Function({required String inputText, required void Function(Object) reportError})) {
      scanner = constructor(inputText: source, reportError: (_) => scannerError = true);
    } else {
      throw StateError('Unsupported analyzer Scanner constructor');
    }
    scanner.configureFeatures(featureSetForOverriding: _features, featureSet: _features);
    final first = scanner.tokenize();
    if (scannerError || diagnostics.errorReported || first.isEof || first.type == TokenType.BAD_INPUT) {
      return null;
    }
    final parser = Parser(
      reporter,
      featureSet: _features,
      languageVersion: _languageVersion,
      lineInfo: LineInfo(scanner.lineStarts),
    );
    final before = first.previous!;
    final end = type ? parser.fastaParser.parseTypeList(before) : parser.fastaParser.parseExpression(before);
    if (diagnostics.errorReported || end.next?.isEof != true) {
      return null;
    }
    final result = parser.astBuilder.pop();
    if (type) {
      return result is List<TypeAnnotation> && result.length == 1 ? result.single : null;
    }
    return result as AstNode?;
  }
}
