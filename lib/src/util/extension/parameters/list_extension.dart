import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Matches signature parameters without resolving their types.
@internal
extension FormalParameterListExtension on List<FormalParameter> {
  /// Finds a named parameter, excluding positional parameters with the same name.
  FormalParameter? namedParameter(String? name) => where((parameter) => parameter.isNamed && parameter.name?.lexeme == name).firstOrNull;

  /// Finds a positional parameter; absent or negative indexes have no match.
  FormalParameter? positionalParameter(int index) {
    if (index < 0) {
      return null;
    }

    return where((parameter) => parameter.isPositional).elementAtOrNull(index);
  }

  /// Maps an overriding parameter to its counterpart in this signature.
  FormalParameter? correspondingParameter(FormalParameter parameter, List<FormalParameter> original) {
    if (parameter.isNamed) {
      return namedParameter(parameter.name?.lexeme);
    }

    var position = 0;

    for (final candidate in original) {
      if (!candidate.isPositional) {
        continue;
      }

      if (candidate == parameter) {
        return positionalParameter(position);
      }

      position++;
    }

    return null;
  }

  /// Pairs arguments with indices into the declaration and its typed inputs.
  /// Defer closures until the other arguments have supplied their contextual types.
  Iterable<(int, Expression)> argumentsForInference(ArgumentList arguments) sync* {
    List<(int, Expression)>? closures;
    final positional = indexed.where((entry) => entry.$2.isPositional).iterator;

    for (final argument in arguments.arguments) {
      final int index;

      if (argument is NamedArgument) {
        index = indexWhere((parameter) => parameter.isNamed && parameter.name?.lexeme == argument.name.lexeme);
      } else if (positional.moveNext()) {
        index = positional.current.$1;
      } else {
        continue;
      }

      if (index >= 0) {
        final input = argument.argumentExpression.unParenthesized;
        if (input is FunctionExpression && arguments.arguments.length > 1) {
          (closures ??= []).add((index, input));
        } else {
          yield (index, input);
        }
      }
    }
    if (closures != null) {
      yield* closures;
    }
  }
}
