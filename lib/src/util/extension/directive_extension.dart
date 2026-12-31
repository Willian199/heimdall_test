import 'package:analyzer/dart/ast/ast.dart';

/// Shared queries for [Directive] nodes.
extension DirectiveExtension on Directive {
  /// Whether this directive imports, exports or declares a library part.
  bool get isDependencyDirective => this is ImportDirective || this is ExportDirective || this is PartDirective || this is PartOfDirective;

  /// Primary URI or the name of a named part-of library.
  String? get targetUri => _DirectiveExtensionSyntax._targetUriOf(this);

  /// Primary URI followed by every conditional branch.
  List<String> get targetUris => List.unmodifiable(_DirectiveExtensionSyntax._targetUrisOf(this));

  /// Conditional URI branches excluding the primary URI.
  List<String> get conditionalTargetUris => List.unmodifiable(_DirectiveExtensionSyntax._conditionalTargetUrisOf(this));

  /// One-based source line in this directive's compilation unit.
  int get line => (root as CompilationUnit).lineInfo.getLocation(offset).lineNumber;
}

/// Stateless source operations; no computed result is retained.
abstract final class _DirectiveExtensionSyntax {
  static String? _targetUriOf(Directive directive) {
    if (directive is UriBasedDirective) {
      return directive.uri.stringValue;
    }

    if (directive is PartOfDirective) {
      return directive.uri?.stringValue ?? directive.libraryName?.toSource();
    }

    return null;
  }

  static List<String> _targetUrisOf(Directive directive) {
    return [
      ?_DirectiveExtensionSyntax._targetUriOf(directive),
      ..._DirectiveExtensionSyntax._conditionalTargetUrisOf(directive),
    ];
  }

  static List<String> _conditionalTargetUrisOf(Directive directive) {
    if (directive is! NamespaceDirective) {
      return const [];
    }

    return [
      for (final configuration in directive.configurations) ?configuration.uri.stringValue,
    ];
  }
}
