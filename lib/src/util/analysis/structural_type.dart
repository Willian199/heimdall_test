import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart' show Keyword;
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Components retain their scopes even when they came from different libraries.
@internal
final class RecordShape {
  const RecordShape(this.positional, this.named);

  final List<TypeUse> positional;
  final Map<String, TypeUse> named;

  RecordShape map(TypeUse Function(TypeUse) transform) =>
      RecordShape(positional.map(transform).toList(), named.map((key, value) => MapEntry(key, transform(value))));

  String get text {
    final fields = [
      for (final type in positional) type.text,
      if (named.isNotEmpty) '{${named.entries.map((field) => '${field.value.text} ${field.key}').join(', ')}}',
    ];
    final comma = positional.length == 1 && named.isEmpty ? ',' : '';
    return '(${fields.join(', ')}$comma)';
  }
}

@internal
typedef FunctionInput = ({TypeUse type, String? name, bool required});

@internal
typedef FunctionBinder = ({String name, TypeUse? bound, TypeParameter? declaration});

/// Invocation uses the original formals when available. Comparisons only use
/// the typed components, so a filter never needs a synthetic syntax tree.
@internal
final class FunctionTypeUse {
  const FunctionTypeUse(this.returnType, this.inputs, this.binders, {this.parameters});

  final TypeUse returnType;
  final List<FunctionInput> inputs;
  final List<FunctionBinder> binders;
  final FormalParameterList? parameters;

  /// Named inputs match by name, independently of declaration order.
  FunctionInput? inputAt(int index, String? name) {
    if (name != null) {
      return inputs.where((input) => input.name == name).firstOrNull;
    }
    final input = inputs.elementAtOrNull(index);
    return input?.name == null ? input : null;
  }

  FunctionTypeUse map(TypeUse Function(TypeUse) transform) => FunctionTypeUse(
    transform(returnType),
    [for (final input in inputs) (type: transform(input.type), name: input.name, required: input.required)],
    [
      for (final binder in binders)
        (name: binder.name, bound: binder.bound == null ? null : transform(binder.bound!), declaration: binder.declaration),
    ],
    parameters: parameters,
  );

  String get text {
    final generics = [
      for (final binder in binders)
        if (binder.bound == null) binder.name else '${binder.name} extends ${binder.bound!.text}',
    ];
    final typeParameters = generics.isEmpty ? '' : '<${generics.join(', ')}>';
    final required = <String>[];
    final optional = <String>[];
    final named = <String>[];
    for (final input in inputs) {
      if (input.name != null) {
        named.add('${input.required ? 'required ' : ''}${input.type.text} ${input.name}');
      } else {
        (input.required ? required : optional).add(input.type.text);
      }
    }
    final parameters = [...required, if (optional.isNotEmpty) '[${optional.join(', ')}]', if (named.isNotEmpty) '{${named.join(', ')}}'];
    return '${returnType.text} ${Keyword.FUNCTION.lexeme}$typeParameters(${parameters.join(', ')})';
  }
}
