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

  /// Pairs arguments with their formal parameters in evaluation order.
  Iterable<(FormalParameter, Expression)> matchedArguments(ArgumentList arguments) sync* {
    final positional = where((parameter) => parameter.isPositional).iterator;

    for (final argument in arguments.arguments) {
      final FormalParameter? parameter;

      if (argument is NamedArgument) {
        parameter = namedParameter(argument.name.lexeme);
      } else if (positional.moveNext()) {
        parameter = positional.current;
      } else {
        continue;
      }

      if (parameter != null) {
        yield (parameter, argument.argumentExpression);
      }
    }
  }
}
