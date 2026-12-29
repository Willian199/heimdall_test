import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Arguments associated with a directly named type parameter in one call.
@internal
typedef GenericArgument = ({Expression expression, bool nullable});

/// Matches arguments once in formal parameter order, before type inference.
@internal
final class GenericArgumentCollector {
  const GenericArgumentCollector();

  Map<String, List<GenericArgument>> collect(
    FormalParameterList? parameters,
    ArgumentList arguments,
    HeimdallDeclaration? model,
  ) {
    final result = <String, List<GenericArgument>>{};

    if (parameters == null) {
      return result;
    }

    final positional = arguments.arguments.whereType<Expression>().iterator;
    late final named = _namedArguments(arguments);
    late final fields = _fieldTypes(model);

    for (final formal in parameters.parameters) {
      final Expression? argument;

      if (formal.isNamed) {
        argument = named[formal.name?.lexeme];
      } else if (positional.moveNext()) {
        argument = positional.current;
      } else {
        continue;
      }

      if (argument == null) {
        continue;
      }

      var type = formal.type;

      if (formal is FieldFormalParameter && fields.containsKey(formal.name.lexeme)) {
        type = fields[formal.name.lexeme];
      }

      if (type is! NamedType || type.importPrefix != null) {
        continue;
      }

      result.putIfAbsent(type.name.lexeme, () => []).add((
        expression: argument,
        nullable: type.question != null,
      ));
    }

    return result;
  }

  Map<String, Expression> _namedArguments(ArgumentList arguments) {
    final named = <String, Expression>{};

    for (final argument in arguments.arguments.whereType<NamedArgument>()) {
      named.putIfAbsent(argument.name.lexeme, () => argument.argumentExpression);
    }

    return named;
  }

  Map<String, TypeAnnotation?> _fieldTypes(HeimdallDeclaration? model) {
    return {
      for (final field in model?.fieldVariables ?? const <VariableDeclaration>[])
        if (field.parent case VariableDeclarationList(:final type)) field.name.lexeme: type,
    };
  }
}
