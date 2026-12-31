import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/function_return_collector.dart';
import 'package:heimdall_test/src/util/analysis/language_types.dart';
import 'package:heimdall_test/src/util/analysis/static_expression_context.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Combines return paths and yields within the active static evaluation.
@internal
final class StaticReturnTypeResolver {
  const StaticReturnTypeResolver(this._context);

  final StaticExpressionContext _context;

  TypeUse? resolve(FunctionBody body, CompilationUnitMember source, {ReferenceLibrary? library}) {
    TypeUse? result;

    if (body is ExpressionFunctionBody) {
      result = _context.expression(body.expression, source, library: library);
    } else if (body is BlockFunctionBody) {
      final visitor = FunctionReturnCollector();
      body.block.accept(visitor);
      final values = <TypeUse?>[];

      if (body.isGenerator) {
        for (final yielded in visitor.yields) {
          values.add(_yieldedType(yielded, source, asynchronous: body.isAsynchronous, library: library));
        }
      } else {
        for (final value in visitor.values) {
          final type = value == null
              ? source.sdkType('Null', _context.project, library: library)
              : _context.expression(value, source, library: library);

          values.add(type);
        }
      }

      if (!body.isGenerator && values.isNotEmpty) {
        final completesNormally = FunctionReturnCollector.canCompleteNormally(body.block);

        if (completesNormally == null) {
          return null;
        }

        if (completesNormally) {
          values.add(source.sdkType('Null', _context.project, library: library));
        }
      }

      if (values.isNotEmpty) {
        result = _context.hierarchy.commonTypeOf(values, source, library: library);
      } else if (!body.isGenerator && FunctionReturnCollector.canCompleteNormally(body.block) == false) {
        result = LanguageTypes.bottom(_context.project, source);
      } else {
        result = source.sdkType('Null', _context.project, library: library);
      }
    }

    if (result == null) {
      return null;
    }

    if (body.isGenerator) {
      return _context.project.languageTypes.generator(asynchronous: body.isAsynchronous)?.instantiate([result]);
    }

    if (body.isAsynchronous) {
      return _context.project.languageTypes.future?.instantiate([_context.hierarchy.awaited(result)]);
    }

    return result;
  }

  TypeUse? _yieldedType(YieldStatement statement, CompilationUnitMember source, {required bool asynchronous, ReferenceLibrary? library}) {
    final type = _context.expression(statement.expression, source, library: library);

    if (type == null || statement.star == null) {
      return type;
    }

    final contract = _context.project.languageTypes.generator(asynchronous: asynchronous);
    return _context.hierarchy.argumentsAs(type, contract)?.singleOrNull;
  }
}
