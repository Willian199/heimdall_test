import 'package:analyzer/dart/ast/token.dart' show Keyword;
import 'package:meta/meta.dart';

/// The public display name of a callable, independent of its signature.
@internal
abstract final class FunctionTypeSyntax {
  static String name({required bool nullable}) => '${Keyword.FUNCTION.lexeme}${nullable ? '?' : ''}';
}
