import 'package:analyzer/dart/element/element.dart';

import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/extension_reference_evaluation.dart';
import 'package:meta/meta.dart';

typedef _ResolvedReferences = ({Set<Element> elements, bool hasUnresolvedIdentifiers});

/// Finds referenced declarations through the subject's local library directives.
abstract final class DeclarationDependencyProcessor {
  /// Returns local type dependencies. A package filter also consults permitted
  /// external types without adding them to the project's validation subjects.
  /// Results are immutable and computed afresh for each operation.
  static List<DeclarationDependency> declarationDependenciesFrom(
    HeimdallDeclaration item,
    HeimdallProject project, {
    String? fromPackage,
    bool includeExternal = false,
  }) {
    final local = _collectDependencies(
      item,
      project,
      includeValues: false,
      whereTarget: fromPackage == null ? null : (target) => target.unit.package.name == fromPackage,
    );
    final options = project.referenceOptions;
    if (fromPackage == null && !includeExternal || options.packages.isEmpty && options.packageLibraries.isEmpty && options.sdkLibraries.isEmpty) {
      return local;
    }
    return List.unmodifiable([
      ...local,
      for (final (edge, target) in resolvedTypeDependencies(item, project))
        if (target.library != null && (fromPackage == null || edge.target.unit.package.name == fromPackage)) edge,
    ]);
  }

  /// Resolve each written name once, retaining its namespace for aliases and
  /// ancestors. Stop as soon as the caller has sufficient evidence.
  @internal
  static Iterable<(DeclarationDependency, ReferenceTypeDeclaration)> resolvedTypeDependencies(
    HeimdallDeclaration item,
    HeimdallProject project, {
    bool Function(String)? directName,
  }) sync* {
    final scope = item.unit;
    final lookup = project.referenceTypes;
    final names = <(String?, String)>{};
    late final references = _resolvedReferences(item);
    for (final use in item.declarationReferences) {
      final prefix = use.prefix;
      final name = use.name;
      if (use.shadowed || !names.add((prefix, name))) {
        continue;
      }
      final aliasesOnly = directName != null && !directName(name) && (prefix == null || !directName('$prefix.$name'));
      for (final (directive, uri, target) in lookup.dependencyRoutes(scope, name, prefix: prefix, aliasesOnly: aliasesOnly)) {
        final model = target.model;
        if (model == null) {
          continue;
        }
        if (_declarationReferencesTarget(item, model.node, directive, references, scope.libraryTypeNames, scope.libraryValueNames, project)) {
          yield ((directive: directive, target: model, targetUri: uri), target);
        }
      }
    }
  }

  /// Returns referenced types and top-level values for architecture rules.
  ///
  /// Class predicates deliberately retain the type-only query above. Both queries
  /// use the same project namespace for privacy, parts, and import combinators.
  /// [whereTarget] limits usage analysis to targets relevant to the caller.
  /// Extension resolution still considers every visible competing extension.
  static List<DeclarationDependency> allDeclarationDependenciesFrom(
    HeimdallDeclaration item,
    HeimdallProject project, {
    bool Function(HeimdallDeclaration target)? whereTarget,
  }) => _collectDependencies(item, project, includeValues: true, whereTarget: whereTarget);

  // Each branch's namespace is consumed once. Separate output lists preserve
  // the public order: type dependencies first, followed by value dependencies.
  static List<DeclarationDependency> _collectDependencies(
    HeimdallDeclaration item,
    HeimdallProject project, {
    required bool includeValues,
    bool Function(HeimdallDeclaration target)? whereTarget,
  }) {
    final namespace = project.declarationNamespace;
    final scope = item.unit;
    final references = _resolvedReferences(item);
    final valueReferences = includeValues ? ValueReferenceIndex(item, project) : null;
    final localTypeNames = scope.libraryTypeNames;
    final localValueNames = scope.libraryValueNames;
    final dependencies = <DeclarationDependency>[];
    final valueDependencies = <DeclarationDependency>[];
    final imports = <ExtensionImport>[];
    final candidateExtensions = <HeimdallDeclaration>{};
    final branches = <({Directive directive, String uri, List<DeclarationSymbol> symbols})>[];
    for (final directive in scope.libraryDependencies) {
      for (final branch in project.resolveDirective(directive).resolvedTargets) {
        final symbols = <DeclarationSymbol>[];
        for (final symbol in namespace.visibleSymbols(directive, branch.file)) {
          final model = symbol.declaration;
          final isExtension = model.node is ExtensionDeclaration;
          // A stronger competitor can be outside the requested target layer.
          if (isExtension && directive is ImportDirective) {
            imports.add((directive: directive, file: branch.file, model: model));
          }
          if (whereTarget == null || whereTarget(model)) {
            symbols.add(symbol);
            if (isExtension) {
              candidateExtensions.add(model);
            }
          }
        }
        branches.add((directive: directive, uri: branch.uri, symbols: symbols));
      }
    }

    late final referencedExtensions = ExtensionReferenceEvaluation(item, project).resolveCandidates(candidateExtensions, imports: imports);

    for (final branch in branches) {
      final directive = branch.directive;
      for (final symbol in branch.symbols) {
        final target = symbol.declaration;
        if (symbol.kind == DeclarationSymbolKind.type) {
          final referencesType = _declarationReferencesTarget(item, target.node, directive, references, localTypeNames, localValueNames, project);
          final referencesExtension = !referencesType && target.node is ExtensionDeclaration && referencedExtensions.contains(target.node);
          if (referencesType || referencesExtension) {
            dependencies.add((directive: directive, target: target, targetUri: branch.uri));
          }
          continue;
        }

        if (valueReferences == null || target.unit == item.unit) {
          continue;
        }

        final hiddenByLocalName =
            directive is ImportDirective &&
            directive.prefix == null &&
            (localTypeNames.contains(symbol.name) || localValueNames.contains(symbol.name));

        if (hiddenByLocalName) {
          continue;
        }

        if (valueReferences.references(symbol, directive)) {
          valueDependencies.add((directive: directive, target: target, targetUri: branch.uri));
        }
      }
    }

    dependencies.addAll(valueDependencies);
    return List.unmodifiable(dependencies);
  }

  /// Returns only target declarations from [DeclarationDependencyProcessor.declarationDependenciesFrom].
  static List<HeimdallDeclaration> targetDeclarations(
    HeimdallDeclaration item,
    HeimdallProject project,
  ) {
    final dependencies = declarationDependenciesFrom(item, project);
    return dependencies.map((dependency) => dependency.target).toList();
  }

  static bool _declarationReferencesTarget(
    HeimdallDeclaration item,
    CompilationUnitMember target,
    Directive directive,
    _ResolvedReferences references,
    Set<String> localTypeNames,
    Set<String> localValueNames,
    HeimdallProject project,
  ) {
    final targetName = target.name;

    // An unprefixed import cannot supply a name declared in the same library.
    if (directive is ImportDirective && directive.prefix == null && localTypeNames.contains(targetName)) {
      return false;
    }

    final targetElement = target.declaredFragment?.element;

    if (targetElement != null && references.elements.contains(targetElement)) {
      return true;
    }

    // Conditional directives intentionally model every possible platform branch,
    // while the analyzer binds identifiers only to the active branch.
    final needsSyntaxFallback = targetElement == null || references.hasUnresolvedIdentifiers || directive.targetUris.length > 1;

    if (!needsSyntaxFallback) {
      return false;
    }

    if (targetName.startsWith('<')) {
      return false;
    }

    final prefix = directive is ImportDirective ? directive.prefix?.name : null;
    return item.declarationReferences.any((occurrence) {
      if (occurrence.name != targetName || occurrence.prefix != prefix || occurrence.shadowed) {
        return false;
      }
      // A real prefix rules out the alternative reading of new Type.named().
      if (occurrence.node is ConstructorName) {
        return !item.unit.libraryDependencies.whereType<ImportDirective>().any((import) => import.prefix?.name == targetName);
      }
      if (!occurrence.isExpression) {
        return true;
      }
      // The collector knows lexical bindings, but a bare identifier can also
      // refer to a member inherited from a different declaration.
      final binding = prefix ?? targetName;
      return !localValueNames.contains(binding) && !occurrence.node.hasValueReceiver(binding, project, owner: item);
    });
  }

  static _ResolvedReferences _resolvedReferences(HeimdallDeclaration declaration) {
    // Parsed snapshots have no semantic elements. Avoid materializing and
    // scanning the whole unit's location index just to rediscover that fact.
    if (!declaration.unit.isResolved) {
      return (elements: const <Element>{}, hasUnresolvedIdentifiers: true);
    }

    final elements = <Element>{};
    var unresolved = false;

    for (final entry in declaration.unit.syntaxLocations.nodes) {
      final node = entry.node;

      if (node.offset < declaration.node.offset || node.end > declaration.node.end) {
        continue;
      }

      if (node is! SimpleIdentifier && node is! NamedType) {
        continue;
      }

      final element = node is SimpleIdentifier ? node.element : (node as NamedType).element;

      if (element == null) {
        unresolved = true;
      } else {
        elements.add(element);
      }
    }

    return (elements: elements, hasUnresolvedIdentifiers: unresolved);
  }
}
