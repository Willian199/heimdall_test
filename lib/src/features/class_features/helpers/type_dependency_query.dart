import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Matches a dependency by type name while retaining the source of each use.
final class TypeDependencyQuery {
  /// Uses the same comparison for selection and validation.
  TypeDependencyQuery(String label, this._test, this._resolution, this._package, {bool reportMatch = false})
    : _label = label.withPackageOrigin(_package, resolution: _resolution),
      _reportMatch = reportMatch;

  final String _label;
  final bool Function(String) _test;
  final TypeResolution? _resolution;
  final String? _package;
  final bool _reportMatch;

  String get _description => 'depend on classes with type name that $_label';

  Iterable<(AstNode, String)> _matches(HeimdallDeclaration item, HeimdallProject project) sync* {
    if (_resolution == TypeResolution.textual) {
      for (final use in item.declarationReferences) {
        if (use.isExpression) {
          continue;
        }
        if (_test(use.name)) {
          yield (use.node, use.name);
        } else if (use.prefix != null && _test('${use.prefix}.${use.name}')) {
          yield (use.node, '${use.prefix}.${use.name}');
        }
      }
      return;
    }
    final dependencies = DeclarationDependencyProcessor.declarationDependenciesFrom(
      item,
      project,
      fromPackage: _resolution == null ? _package : null,
      includeExternal: _resolution != null,
    );
    final query = TypeNameQuery(project, _resolution, _package, includeTypeArguments: false);
    late final emitted = <(Directive, String)>{};
    for (final dependency in dependencies) {
      final directive = dependency.directive;
      final name = dependency.target.name;
      final prefix = directive is ImportDirective ? directive.prefix?.name : null;
      final inherited = directive.parent != item.unit.unit;
      late final uses = item.declarationReferences.where((use) => !use.shadowed && use.name == name && use.prefix == prefix);
      if (_resolution == null) {
        if (_test(name)) {
          // Imports inherited by a part have offsets in a different file.
          final location = inherited ? uses.firstOrNull?.node ?? item.node : directive;
          yield (location, name);
        }
        continue;
      }
      final target = project.referenceTypes
          .dependencyCandidates(item.unit, name, prefix: prefix)
          .where((candidate) => candidate.model == dependency.target)
          .firstOrNull;
      if (target == null) {
        continue;
      }
      for (final use in uses) {
        final type = switch (use.node) {
          NamedType node => TypeUse.fromAnnotation(annotation: node, source: item.node),
          _ => TypeUse(name: prefix == null ? name : '$prefix.$name', source: item.node),
        };
        final resolved = TypeRelations.resolveRelationshipType(type, project, initialLookup: (reference: target));
        if (resolved == null) {
          continue;
        }
        final match = query.names(type, resolved: resolved).where(_test).firstOrNull;
        if (match != null) {
          if (emitted.add((directive, match))) {
            yield (inherited ? use.node : directive, match);
          }
          break;
        }
      }
    }
  }

  /// Selects declarations with a matching dependency.
  HeimdallPredicate<HeimdallDeclaration> predicate({bool prohibited = false}) =>
      HeimdallPredicate(prohibited ? 'not $_description' : _description, (item, project) => _matches(item, project).isNotEmpty != prohibited);

  /// Reports the local directive or the written occurrence within a part.
  HeimdallCondition<HeimdallDeclaration> condition({bool prohibited = false}) => HeimdallCondition(prohibited ? 'not $_description' : _description, (
    item,
    project,
  ) {
    final matches = _matches(item, project);
    final findings = <HeimdallValidationInfo>[];
    var found = false;
    for (final (node, name) in matches) {
      found = true;
      if (prohibited || _reportMatch) {
        final location = item.sourceLocationAt(node.offset);
        findings.add(
          HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: location.line,
            column: _reportMatch ? location.column : null,
            message: '${item.name} depends on ${prohibited ? 'forbidden' : 'matching'} $name'.withPackageOrigin(_package, resolution: _resolution),
          ),
        );
      }
      if (!prohibited) {
        break;
      }
    }
    if (!prohibited && !found) {
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} does not depend on a matching class'.withPackageOrigin(_package, resolution: _resolution),
        ),
      );
    }
    return HeimdallFindings(subject: item, passed: found != prohibited, findings: findings);
  });
}
