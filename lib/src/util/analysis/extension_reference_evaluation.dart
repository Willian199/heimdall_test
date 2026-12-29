import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/extension/extension_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension/simple_identifier_extension.dart';
import 'package:heimdall_test/src/util/extension_applicability.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final nullableSuffix = RegExp(r'\?$');
  static final identifier = RegExp(r'^[A-Za-z_$][\w$]*$');
}

/// One imported extension before target filtering, including its branch.
@internal
typedef ExtensionImport = ({ImportDirective directive, HeimdallSourceFile file, HeimdallDeclaration model});

typedef _ReceiverType = ({String name, CompilationUnitMember source});

/// Finds implicit extension accesses using the importer's cached expressions.
///
/// Resolved elements are authoritative. For parsed sources, only receivers with
/// a recoverable static type participate; dynamic dispatch is never inferred to
/// be an extension call. Candidates must be visible, applicable and most specific.
@internal
final class ExtensionReferenceEvaluation {
  /// Collects accesses and visible extensions for the imported declaration.
  ExtensionReferenceEvaluation(this._declaration, this._project);

  final HeimdallDeclaration _declaration;

  CompilationUnitMember get _item => _declaration.node;

  HeimdallDeclaration _modelOf(CompilationUnitMember node) => identical(node, _item) ? _declaration : _project.declarationOf(node);

  HeimdallSourceFile _unitOf(CompilationUnitMember node) => identical(node, _item) ? _declaration.unit : _project.unitOf(node);

  ({Map<ExtensionDeclaration, HeimdallDeclaration> extensions, Map<ExtensionDeclaration, Set<(ImportDirective, HeimdallSourceFile)>> origins})
  _visibleExtensions([Iterable<ExtensionImport>? imports]) {
    final item = _declaration;
    final extensions = <ExtensionDeclaration, HeimdallDeclaration>{};
    final origins = <ExtensionDeclaration, Set<(ImportDirective, HeimdallSourceFile)>>{};
    final scope = item.unit;
    final localTypeNames = scope.libraryTypeNames;
    for (final file in scope.libraryUnits) {
      for (final model in file.members) {
        final node = model.node;
        if (node is ExtensionDeclaration && node.onClause != null) {
          extensions[node] = model;
        }
      }
    }

    for (final imported in imports ?? _extensionImports(scope)) {
      final model = imported.model;
      final node = model.node;
      if (node is ExtensionDeclaration && node.onClause != null && !localTypeNames.contains(model.name)) {
        extensions[node] = model;
        (origins[node] ??= {}).add((imported.directive, imported.file));
      }
    }

    return (extensions: extensions, origins: origins);
  }

  Iterable<ExtensionImport> _extensionImports(HeimdallSourceFile scope) sync* {
    for (final directive in scope.libraryDependencies.whereType<ImportDirective>()) {
      for (final branch in _project.resolveDirective(directive).resolvedTargets) {
        for (final symbol in _project.declarationNamespace.visibleSymbols(directive, branch.file)) {
          if (symbol.declaration.node is ExtensionDeclaration) {
            yield (directive: directive, file: branch.file, model: symbol.declaration);
          }
        }
      }
    }
  }

  List<ExtensionAccessOccurrence> get _accesses => _declaration.extensionAccesses;

  final HeimdallProject _project;
  final _resolving = <Expression>{};

  /// Whether [extension] supplies a member used implicitly by the declaration.
  bool references(ExtensionDeclaration extension) {
    late final model = _modelOf(extension);
    final accesses = _accesses.where((access) => _provides(model, access)).toList();

    if (accesses.isEmpty) {
      return false;
    }

    final visible = _visibleExtensions();

    if (!visible.extensions.containsKey(extension)) {
      return false;
    }

    return accesses.any((access) => _resolve(access, visible.extensions, visible.origins).contains(extension));
  }

  Set<ExtensionDeclaration> referencedExtensions({Set<ExtensionDeclaration>? candidates}) {
    if (_accesses.isEmpty) {
      return const {};
    }

    return resolveCandidates(candidates?.map(_modelOf).toSet());
  }

  /// Keep competitors from the full namespace even when a layer limits targets.
  Set<ExtensionDeclaration> resolveCandidates(Set<HeimdallDeclaration>? candidates, {Iterable<ExtensionImport>? imports}) {
    final accesses = candidates == null ? _accesses : _accesses.where((access) => candidates.any((model) => _provides(model, access))).toList();
    if (accesses.isEmpty) {
      return const {};
    }

    final visible = _visibleExtensions(imports);

    return Set.unmodifiable({
      for (final access in accesses)
        for (final extension in _resolve(access, visible.extensions, visible.origins))
          if (candidates == null || candidates.contains(visible.extensions[extension])) extension,
    });
  }

  Set<ExtensionDeclaration> _resolve(
    ExtensionAccessOccurrence access,
    Map<ExtensionDeclaration, HeimdallDeclaration> extensions,
    Map<ExtensionDeclaration, Set<(ImportDirective, HeimdallSourceFile)>> origins,
  ) {
    final element = access.element;

    if (element != null) {
      return {
        for (final extension in extensions.keys)
          if (extension.declaredFragment?.element == element.enclosingElement) extension,
      };
    }

    final providing = [
      for (final entry in extensions.entries)
        if (_provides(entry.value, access)) entry.key,
    ];

    if (providing.isEmpty) {
      return {};
    }

    var receiver = _type(access.receiver);

    if (receiver == null || receiver.name == 'dynamic' || receiver.name == 'void') {
      return {};
    }

    if (access.nullAware && receiver.name.endsWith('?')) {
      receiver = (name: receiver.name.substring(0, receiver.name.length - 1), source: receiver.source);
    }

    if (TypeAssignability.hasInstanceMember(TypeUse.parse(text: receiver.name, source: receiver.source), access.name, _project)) {
      return {};
    }

    final applicable = <ExtensionApplicability>[];

    for (final extension in providing) {
      final match = extension.applicabilityFor(receiver.source, receiver.name, _project);

      if (match != null) {
        applicable.add(match);
      }
    }

    bool isShadowed(ExtensionApplicability candidate) {
      return applicable.any((other) {
        if (other == candidate || !_canCoexist(other.extension, candidate.extension, origins)) {
          return false;
        }

        return other.isMoreSpecificThan(candidate);
      });
    }

    return {
      for (final candidate in applicable)
        if (!isShadowed(candidate)) candidate.extension,
    };
  }

  bool _provides(HeimdallDeclaration extension, ExtensionAccessOccurrence access) {
    return extension.methods.any((method) {
      if (method.isStatic || method.name.lexeme != access.name) {
        return false;
      }

      if (method.isGetter && !access.read) {
        return false;
      }

      return !method.isSetter || access.write;
    });
  }

  bool _canCoexist(
    ExtensionDeclaration left,
    ExtensionDeclaration right,
    Map<ExtensionDeclaration, Set<(ImportDirective, HeimdallSourceFile)>> origins,
  ) {
    final leftOrigins = origins[left];
    final rightOrigins = origins[right];

    if (leftOrigins == null || rightOrigins == null) {
      return true;
    }

    return leftOrigins.any((a) => rightOrigins.any((b) => a.$1 != b.$1 || a.$2 == b.$2));
  }

  ClassMember? _instanceMember(HeimdallDeclaration declaration, String name, Set<CompilationUnitMember> visited) {
    final owner = declaration.node;
    if (!visited.add(owner)) {
      return null;
    }

    for (final method in declaration.methods) {
      if (!method.isStatic && method.name.lexeme == name) {
        return method;
      }
    }

    for (final field in declaration.fields) {
      if (!field.isStatic && field.fields.variables.any((variable) => variable.name.lexeme == name)) {
        return field;
      }
    }

    final parents = switch (owner) {
      ClassDeclaration(:final extendsClause, :final withClause, :final implementsClause) => [
        ...?withClause?.mixinTypes.reversed,
        if (extendsClause != null) extendsClause.superclass,
        ...?implementsClause?.interfaces,
      ],
      ClassTypeAlias(:final superclass, :final withClause) => [...withClause.mixinTypes.reversed, superclass],
      MixinDeclaration(:final onClause) => [...?onClause?.superclassConstraints],
      EnumDeclaration(:final withClause) => [...?withClause?.mixinTypes.reversed],
      _ => <NamedType>[],
    };

    for (final parent in parents) {
      final target = owner.declarationModelNamed(_project, parent.referenceName);
      final member = target == null ? null : _instanceMember(target, name, visited);

      if (member != null) {
        return member;
      }
    }

    return null;
  }

  _ReceiverType? _type(Expression expression) {
    if (!_resolving.add(expression)) {
      return null;
    }

    try {
      return _inferType(expression);
    } finally {
      _resolving.remove(expression);
    }
  }

  CompilationUnitMember _source(AstNode node) {
    for (var current = node; current.parent != null; current = current.parent!) {
      if (current is CompilationUnitMember && current.parent is CompilationUnit) {
        return current;
      }
    }

    return _item;
  }

  _ReceiverType? _inferType(Expression expression) {
    final source = _source(expression);
    final resolved = expression.staticType;

    if (resolved != null) {
      return (name: resolved.getDisplayString(), source: source);
    }

    switch (expression) {
      case ParenthesizedExpression(:final expression):
        return _type(expression);

      case AsExpression(:final type):
        return (name: type.toSource(), source: source);

      case PostfixExpression(:final operand, :final operator) when operator.lexeme == '!':
        final type = _type(operand);

        return type == null ? null : (name: type.name.replaceFirst(_RegexPatterns.nullableSuffix, ''), source: type.source);

      case IntegerLiteral():
        return (name: 'int', source: source);

      case DoubleLiteral():
        return (name: 'double', source: source);

      case StringLiteral():
        return (name: 'String', source: source);

      case BooleanLiteral():
        return (name: 'bool', source: source);

      case InstanceCreationExpression(:final constructorName):
        return (name: constructorName.type.toSource(), source: source);

      case ThisExpression():
        return source is ExtensionDeclaration
            ? source.onClause == null
                  ? null
                  : (name: source.onClause!.extendedType.toSource(), source: source)
            : source.isTypeDeclaration
            ? (name: source.name, source: source)
            : null;

      case SimpleIdentifier():
        return _identifierType(expression, source);

      case PropertyAccess(:final realTarget, :final propertyName):
        return _memberType(realTarget, propertyName.name);

      case PrefixedIdentifier(:final prefix, :final identifier):
        final type = source.declarationNamed(_project, prefix.name);

        if (type is EnumDeclaration && type.body.constants.any((constant) => constant.name.lexeme == identifier.name)) {
          return (name: type.namePart.typeName.lexeme, source: type);
        }

        if (!prefix.hasValueReceiver(prefix.name, _project, owner: identical(source, _item) ? _declaration : null)) {
          final imported = _importedValueType(source, identifier.name, prefix.name);

          if (imported != null) {
            return imported;
          }
        }

        return _memberType(prefix, identifier.name);

      case MethodInvocation(:final target, :final methodName):
        late final scope = _unitOf(source);
        final reference = target == null ? methodName.name : '${target.toSource()}.${methodName.name}';
        final constructor = source.declarationNamed(_project, reference);

        if (constructor != null && constructor is! ExtensionDeclaration) {
          return (name: '$reference${expression.typeArguments?.toSource() ?? ''}', source: source);
        }

        if (target != null) {
          final result = _memberType(target, methodName.name);

          if (result != null) {
            return result;
          }
        } else {
          if (methodName.isShadowedValue) {
            return null;
          }

          for (final file in scope.libraryUnits) {
            for (final function in file.topLevelFunctions) {
              if (function.name.lexeme == methodName.name && function.returnType != null) {
                return (name: function.returnType!.toSource(), source: function);
              }
            }
          }
        }

        final prefix = target is SimpleIdentifier ? target.name : null;

        if (target is SimpleIdentifier && target.hasValueReceiver(target.name, _project, owner: identical(source, _item) ? _declaration : null)) {
          return null;
        }

        if (target == null || prefix != null) {
          for (final directive in scope.libraryDependencies.whereType<ImportDirective>()) {
            if (directive.prefix?.name != prefix) {
              continue;
            }

            for (final branch in _project.resolveDirective(directive).resolvedTargets) {
              for (final symbol in _project.declarationNamespace.visibleSymbols(directive, branch.file, name: methodName.name)) {
                final function = symbol.declaration.node;

                if (symbol.name == methodName.name && function is FunctionDeclaration && function.returnType != null) {
                  return (name: function.returnType!.toSource(), source: function);
                }
              }
            }
          }
        }

      default:
        return null;
    }

    return null;
  }

  _ReceiverType? _importedValueType(CompilationUnitMember source, String name, String? prefix) {
    final scope = _unitOf(source);

    if (prefix == null && scope.libraryNames.contains(name)) {
      return null;
    }

    for (final directive in scope.libraryDependencies.whereType<ImportDirective>()) {
      if (directive.prefix?.name != prefix) {
        continue;
      }

      for (final branch in _project.resolveDirective(directive).resolvedTargets) {
        for (final symbol in _project.declarationNamespace.visibleSymbols(directive, branch.file, name: name)) {
          if (symbol.name != name) {
            continue;
          }

          final declaration = symbol.declaration.node;

          if (declaration is TopLevelVariableDeclaration) {
            for (final variable in declaration.variables.variables) {
              if (variable.name.lexeme == name) {
                return _variableType(variable);
              }
            }
          } else if (declaration is FunctionDeclaration && declaration.isGetter && declaration.returnType != null) {
            return (name: declaration.returnType!.toSource(), source: declaration);
          }
        }
      }
    }

    return null;
  }

  _ReceiverType? _memberType(Expression receiver, String name) {
    final type = _type(receiver);

    if (type == null || type.name == 'dynamic') {
      return null;
    }

    final owner = type.source.declarationModelNamed(_project, type.name.split('<').first.replaceAll('?', ''));
    final member = owner == null ? null : _instanceMember(owner, name, {});

    if (member is MethodDeclaration && member.returnType != null) {
      return (name: member.returnType!.toSource(), source: _source(member));
    }

    if (member is FieldDeclaration) {
      for (final variable in member.fields.variables) {
        if (variable.name.lexeme == name) {
          return _variableType(variable);
        }
      }
    }

    return null;
  }

  _ReceiverType? _variableType(VariableDeclaration variable) {
    final parent = variable.parent;

    if (parent is VariableDeclarationList && parent.type != null) {
      return (name: parent.type!.toSource(), source: _source(variable));
    }

    return variable.initializer == null ? null : _type(variable.initializer!);
  }

  _ReceiverType _lexicalType(SimpleIdentifier reference, _ReceiverType type, AstNode binding) {
    var name = type.name;
    var source = type.source;
    final bareName = name.endsWith('?') ? name.substring(0, name.length - 1) : name;

    if (_RegexPatterns.identifier.hasMatch(bareName)) {
      for (var ancestor = reference.parent; ancestor != null; ancestor = ancestor.parent) {
        final parameters = switch (ancestor) {
          MethodDeclaration(:final typeParameters) || FunctionExpression(:final typeParameters) => typeParameters,
          ClassDeclaration(:final namePart) => namePart.typeParameters,
          ExtensionDeclaration(:final typeParameters) || MixinDeclaration(:final typeParameters) => typeParameters,
          _ => null,
        };
        final parameter = parameters?.typeParameters.where((parameter) => parameter.name.lexeme == bareName).firstOrNull;

        if (parameter != null) {
          final bound = parameter.bound?.toSource() ?? 'Object?';
          name = name.endsWith('?') && !bound.endsWith('?') ? '$bound?' : bound;
          source = _source(reference);
          break;
        }
      }
    }

    final file = _unitOf(_source(reference));
    final promoted = file.flowPromotions.promotedType(reference, name, binding);

    return (name: promoted.name, source: promoted.annotation == null ? source : _source(promoted.annotation!));
  }

  _ReceiverType? _identifierType(SimpleIdentifier reference, CompilationUnitMember source) {
    for (var ancestor = reference.parent; ancestor != null; ancestor = ancestor.parent) {
      final parameters = switch (ancestor) {
        MethodDeclaration(:final parameters) || FunctionExpression(:final parameters) => parameters?.parameters,
        ConstructorDeclaration(:final parameters) => parameters.parameters,
        _ => null,
      };

      for (final parameter in parameters ?? <FormalParameter>[]) {
        if (parameter.name?.lexeme != reference.name) {
          continue;
        }

        final annotation = parameter.functionTypedSuffix == null ? parameter.type : null;

        if (annotation != null) {
          return _lexicalType(reference, (name: annotation.toSource(), source: source), parameter);
        }

        if (parameter is! FieldFormalParameter) {
          return null;
        }

        for (final variable in _modelOf(source).fieldVariables) {
          if (variable.name.lexeme == reference.name) {
            final type = _variableType(variable);

            return type == null ? null : _lexicalType(reference, type, parameter);
          }
        }

        return null;
      }

      if (ancestor is Block) {
        for (final statement in ancestor.statements.reversed) {
          if (statement.offset >= reference.offset) {
            continue;
          }

          if (statement is VariableDeclarationStatement) {
            for (final variable in statement.variables.variables) {
              if (variable.name.lexeme == reference.name) {
                final type = _variableType(variable);

                return type == null ? null : _lexicalType(reference, type, variable);
              }
            }
          }
        }
      }
    }

    if (reference.isShadowedValue) {
      return null;
    }

    final member = _instanceMember(_modelOf(source), reference.name, {});

    if (member is MethodDeclaration && member.isGetter && member.returnType != null) {
      return (name: member.returnType!.toSource(), source: _source(member));
    }

    if (member is FieldDeclaration) {
      for (final variable in member.fields.variables) {
        if (variable.name.lexeme == reference.name) {
          return _variableType(variable);
        }
      }
    }

    for (final file in _unitOf(source).libraryUnits) {
      for (final declaration in file.topLevelVariables) {
        for (final variable in declaration.variables.variables) {
          if (variable.name.lexeme == reference.name) {
            return _variableType(variable);
          }
        }
      }
    }

    return _importedValueType(source, reference.name, null);
  }
}
