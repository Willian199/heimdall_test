import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/simple_identifier_extension.dart';

/// Collects written references and lexical shadowing, without resolving names.
///
/// Produces declaration-local evidence for type dependency queries: named types,
/// annotations and supported call/receiver spellings retain their original node,
/// name and prefix. Local parameters, type parameters, patterns and member names
/// are tracked to mark occurrences hidden by syntax in the declaration itself.
///
/// The value-reference collector separately records getter/setter access context.
/// Neither collector chooses an imported destination; library-level shadowing,
/// combinators and resolved elements are considered by utility queries later.
final class DeclarationReferenceCollector {
  /// Creates a stateless collector.
  ///
  /// Lexical scopes exist only in the visitor allocated by [collect]. Reusing
  /// this collector never shares scope state between declarations.
  const DeclarationReferenceCollector();

  /// Returns immutable reference occurrences from [declaration]'s syntax.
  ///
  /// Nested executable scopes are visited with their own declarations and
  /// parameter bindings. Repeated emissions of the same occurrence record are
  /// deduplicated. The resulting `shadowed` flag is declaration-local evidence,
  /// not a complete namespace decision or semantic reference binding.
  List<DeclarationReferenceOccurrence> collect(CompilationUnitMember declaration) {
    final visitor = _DeclarationReferenceVisitor();
    declaration.accept(visitor);
    return List.unmodifiable(visitor.occurrences);
  }
}

/// Maintains lexical and value-member scope stacks for a single traversal.
///
/// Type occurrences check lexical names; expression occurrences also check member
/// names and their written receiver/prefix. Library-level declarations are outside
/// these stacks and must be checked by the query consuming the occurrences.
final class _DeclarationReferenceVisitor extends RecursiveAstVisitor<void> {
  final List<Set<String>> _scopes = [<String>{}];
  final List<Set<String>> _valueMemberScopes = [];

  void _declare(String name) {
    _scopes.last.add(name);
  }

  Iterable<String> _typeParameterNames(TypeParameterList? typeParameters) {
    return typeParameters?.typeParameters.map((parameter) => parameter.name.lexeme) ?? const <String>[];
  }

  Iterable<String> _classNamePartTypeParameterNames(ClassNamePart namePart) {
    return _typeParameterNames(
      namePart.childEntities.whereType<TypeParameterList>().firstOrNull,
    );
  }

  void _withScope(void Function() visit, {Iterable<String> names = const []}) {
    _scopes.add(names.toSet());
    visit();
    _scopes.removeLast();
  }

  void _withValueMembers(CompilationUnitMember owner, void Function() visit) {
    _valueMemberScopes.add({
      for (final field in owner.fields)
        for (final variable in field.fields.variables) variable.name.lexeme,
      for (final method in owner.methods) method.name.lexeme,
      if (owner is ExtensionTypeDeclaration)
        for (final parameter in owner.extensionTypePrimaryConstructor.formalParameters.parameters)
          if (parameter.name != null) parameter.name!.lexeme,
    });
    visit();
    _valueMemberScopes.removeLast();
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    _withValueMembers(
      node,
      () => _withScope(
        () => super.visitClassDeclaration(node),
        names: _classNamePartTypeParameterNames(node.namePart),
      ),
    );
  }

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    _withValueMembers(
      node,
      () => _withScope(
        () => super.visitEnumDeclaration(node),
        names: _classNamePartTypeParameterNames(node.namePart),
      ),
    );
  }

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) {
    _withValueMembers(
      node,
      () => _withScope(
        () => super.visitExtensionDeclaration(node),
        names: _typeParameterNames(node.typeParameters),
      ),
    );
  }

  @override
  void visitExtensionTypeDeclaration(ExtensionTypeDeclaration node) {
    _withValueMembers(
      node,
      () => _withScope(
        () => super.visitExtensionTypeDeclaration(node),
        names: _typeParameterNames(node.extensionTypePrimaryConstructor.typeParameters),
      ),
    );
  }

  @override
  void visitGenericFunctionType(GenericFunctionType node) {
    _withScope(() => super.visitGenericFunctionType(node), names: _typeParameterNames(node.typeParameters));
  }

  @override
  void visitGenericTypeAlias(GenericTypeAlias node) {
    _withScope(
      () => super.visitGenericTypeAlias(node),
      names: _typeParameterNames(node.typeParameters),
    );
  }

  @override
  void visitMixinDeclaration(MixinDeclaration node) {
    _withValueMembers(
      node,
      () => _withScope(
        () => super.visitMixinDeclaration(node),
        names: _typeParameterNames(node.typeParameters),
      ),
    );
  }

  @override
  void visitAnnotation(Annotation node) {
    final parts = node.name.name.split('.');
    _record(node, parts.last, parts.length == 2 ? parts.first : null, expression: true);
    super.visitAnnotation(node);
  }

  @override
  void visitNamedType(NamedType node) {
    _record(node, node.name.lexeme, node.importPrefix?.name.lexeme, expression: false);
    super.visitNamedType(node);
  }

  @override
  void visitBlock(Block node) {
    _withScope(() => super.visitBlock(node));
  }

  @override
  void visitCatchClause(CatchClause node) {
    _withScope(
      () => super.visitCatchClause(node),
      names: [
        if (node.exceptionParameter != null) node.exceptionParameter!.name.lexeme,
        if (node.stackTraceParameter != null) node.stackTraceParameter!.name.lexeme,
      ],
    );
  }

  @override
  void visitPatternVariableDeclarationStatement(PatternVariableDeclarationStatement node) {
    node.declaration.expression.accept(this);
    node.declaration.pattern.accept(this);
    _declarePattern(node.declaration.pattern);
  }

  @override
  void visitForStatement(ForStatement node) {
    _withScope(() {
      _visitLoopParts(node.forLoopParts);
      node.body.accept(this);
    });
  }

  @override
  void visitForElement(ForElement node) {
    _withScope(() {
      _visitLoopParts(node.forLoopParts);
      node.body.accept(this);
    });
  }

  void _visitLoopParts(ForLoopParts parts) {
    // Visit annotations, typed patterns and the iterable before the new
    // for-in bindings become visible in the body.
    parts.accept(this);
    if (parts is ForEachPartsWithDeclaration) {
      _declare(parts.loopVariable.name.lexeme);
    }

    if (parts is ForEachPartsWithPattern) {
      _declarePattern(parts.pattern);
    }
  }

  void _declarePattern(AstNode pattern) {
    if (pattern is DeclaredVariablePattern) {
      _declare(pattern.name.lexeme);
    }

    if (pattern is DeclaredIdentifier) {
      _declare(pattern.name.lexeme);
    }

    pattern.childEntities.whereType<AstNode>().forEach(_declarePattern);
  }

  @override
  void visitIfStatement(IfStatement node) {
    node.expression.accept(this);
    final pattern = node.caseClause?.guardedPattern;
    pattern?.pattern.accept(this);
    _withScope(() {
      pattern?.whenClause?.accept(this);
      node.thenStatement.accept(this);
    }, names: _declaredPatternNames(pattern?.pattern));
    node.elseStatement?.accept(this);
  }

  @override
  void visitIfElement(IfElement node) {
    node.expression.accept(this);
    final pattern = node.caseClause?.guardedPattern;
    pattern?.pattern.accept(this);
    _withScope(() {
      pattern?.whenClause?.accept(this);
      node.thenElement.accept(this);
    }, names: _declaredPatternNames(pattern?.pattern));
    node.elseElement?.accept(this);
  }

  @override
  void visitSwitchPatternCase(SwitchPatternCase node) {
    _withScope(() => super.visitSwitchPatternCase(node), names: _declaredPatternNames(node.guardedPattern.pattern));
  }

  @override
  void visitSwitchExpressionCase(SwitchExpressionCase node) {
    _withScope(() => super.visitSwitchExpressionCase(node), names: _declaredPatternNames(node.guardedPattern.pattern));
  }

  Iterable<String> _declaredPatternNames(AstNode? pattern) sync* {
    if (pattern == null) {
      return;
    }

    if (pattern is DeclaredVariablePattern) {
      yield pattern.name.lexeme;
    }

    if (pattern is DeclaredIdentifier) {
      yield pattern.name.lexeme;
    }

    for (final child in pattern.childEntities.whereType<AstNode>()) {
      yield* _declaredPatternNames(child);
    }
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _declare(node.name.lexeme);
    _withScope(
      () {
        for (final annotation in node.metadata) {
          annotation.accept(this);
        }

        node.functionExpression.typeParameters?.accept(this);
        node.returnType?.accept(this);
        node.functionExpression.parameters?.accept(this);
        final parameterNames =
            node.functionExpression.parameters?.parameters.map((parameter) => parameter.name?.lexeme).whereType<String>() ?? const <String>[];
        _withScope(
          () => node.functionExpression.body.accept(this),
          names: parameterNames,
        );
      },
      names: _typeParameterNames(node.functionExpression.typeParameters),
    );
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    _withScope(
      () {
        node.typeParameters?.accept(this);
        node.parameters?.accept(this);
        final parameterNames = node.parameters?.parameters.map((parameter) => parameter.name?.lexeme).whereType<String>() ?? const <String>[];
        _withScope(() => node.body.accept(this), names: parameterNames);
      },
      names: _typeParameterNames(node.typeParameters),
    );
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;

    if (target == null || target is SimpleIdentifier) {
      _record(node.methodName, node.methodName.name, target is SimpleIdentifier ? target.name : null, expression: true);
    }

    if (target != null) {
      _recordTarget(target);
    }

    super.visitMethodInvocation(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    _withScope(
      () {
        for (final annotation in node.annotationNodes) {
          annotation.accept(this);
        }

        node.typeParameters?.accept(this);
        node.returnType?.accept(this);
        node.parameters?.accept(this);
        final parameterNames = node.parameters?.parameters.map((parameter) => parameter.name?.lexeme).whereType<String>() ?? const <String>[];
        _withScope(() => node.body.accept(this), names: parameterNames);
      },
      names: _typeParameterNames(node.typeParameters),
    );
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    for (final annotation in node.annotationNodes) {
      annotation.accept(this);
    }

    node.parameters.accept(this);
    // Redirect targets are type references, outside the constructor's value
    // parameter scope, and may contain their own written type arguments.
    node.redirectedConstructor?.accept(this);
    final parameterNames = node.parameters.parameters.map((parameter) => parameter.name?.lexeme).whereType<String>();
    _withScope(() {
      for (final initializer in node.initializers) {
        initializer.accept(this);
      }

      node.body.accept(this);
    }, names: parameterNames);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    // A bare type literal such as `return Widget;` is an expression before
    // resolution. Qualified names and calls have their own visitors.
    final parent = node.parent;
    if (parent is PrefixedIdentifier ||
        parent is MethodInvocation ||
        parent is ConstructorName ||
        parent is Annotation ||
        parent is SuperConstructorInvocation ||
        parent is RedirectingConstructorInvocation ||
        parent is PropertyAccess && identical(parent.propertyName, node) ||
        parent is ConstructorFieldInitializer && identical(parent.fieldName, node)) {
      return;
    }
    if (node.isValueReference && node.inGetterContext()) {
      _recordTarget(node);
    }
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _recordTarget(node.prefix);
    _recordTarget(node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    // The parser can represent new Widget.named() as the qualified type
    // Widget.named. Keep the unqualified candidate until imports are known.
    final prefix = node.type.importPrefix;
    if (node.name == null && prefix != null) {
      _record(node, prefix.name.lexeme, null, expression: false);
    }
    super.visitConstructorName(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    node.initializer?.accept(this);

    if (node.parent?.parent is! FieldDeclaration) {
      _declare(node.name.lexeme);
    }
  }

  final occurrences = <DeclarationReferenceOccurrence>[];
  final _emitted = <DeclarationReferenceOccurrence>{};

  void _record(AstNode node, String name, String? prefix, {required bool expression}) {
    // A qualified reference binds its prefix; a type parameter named T cannot
    // hide the type in p.T, but a lexical declaration of p can hide the prefix.
    final bindingName = prefix ?? name;
    final shadowed =
        _scopes.any((scope) => scope.contains(bindingName)) || expression && _valueMemberScopes.any((scope) => scope.contains(bindingName));
    final occurrence = (node: node, name: name, prefix: prefix, isExpression: expression, shadowed: shadowed);

    if (_emitted.add(occurrence)) {
      occurrences.add(occurrence);
    }
  }

  void _recordTarget(Expression expression) {
    if (expression is SimpleIdentifier) {
      _record(expression, expression.name, null, expression: true);
    }

    if (expression is PrefixedIdentifier) {
      _record(expression, expression.prefix.name, null, expression: true);
      _record(expression, expression.identifier.name, expression.prefix.name, expression: true);
    }
  }
}
