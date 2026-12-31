import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/language_types.dart';
import 'package:heimdall_test/src/util/analysis/static_expression_context.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Resolves collection and record literals in the enclosing expression scope.
@internal
final class StaticLiteralResolver {
  const StaticLiteralResolver(this._context);

  final StaticExpressionContext _context;

  TypeUse? collection(TypedLiteral value, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final project = _context.project;
    final explicit = value.typeArguments.scopedTypes(source, library: library);
    final list = value is ListLiteral;
    final elements = value is ListLiteral ? value.elements : (value as SetOrMapLiteral).elements;
    final keys = <TypeUse?>[];
    final values = <TypeUse?>[];

    TypeUse? infer(Expression expression, {bool nullAware = false}) {
      final type = _context.expression(expression, source, library: library);
      if (nullAware && type != null && type.isSdkType(project, 'Null')) {
        return LanguageTypes.bottom(project, source);
      }
      // Null-aware elements narrow nullable types but preserve dynamic.
      return nullAware && type?.name != 'dynamic' ? type?.withoutNull() : type;
    }

    bool collect(CollectionElement element) {
      if (element is IfElement) {
        return collect(element.thenElement) && (element.elseElement == null || collect(element.elseElement!));
      }
      if (element is ForElement) {
        return collect(element.body);
      }
      if (element is MapLiteralEntry) {
        keys.add(infer(element.key, nullAware: element.keyQuestion != null));
        values.add(infer(element.value, nullAware: element.valueQuestion != null));
        return true;
      }
      if (element is SpreadElement) {
        final spread = infer(element.expression);
        if (spread == null) {
          return false;
        }
        final iterable = project.languageTypes.iterable;
        final items = _context.hierarchy.argumentsAs(spread, iterable);
        if (items != null) {
          values.add(items.single);
          return true;
        }
        if (list) {
          return false;
        }
        final mapping = project.languageTypes.map;
        final entries = _context.hierarchy.argumentsAs(spread, mapping);
        if (entries == null) {
          return false;
        }
        keys.add(entries.first);
        values.add(entries.last);
        return true;
      }
      if (element is NullAwareElement) {
        values.add(infer(element.value, nullAware: true));
        return true;
      }
      if (element is Expression) {
        values.add(infer(element));
        return true;
      }
      return false;
    }

    if (explicit.isEmpty && !elements.every(collect)) {
      return null;
    }
    final map = !list && (explicit.length == 2 || explicit.isEmpty && (elements.isEmpty || keys.isNotEmpty));
    final arguments = [
      if (explicit.isNotEmpty)
        ...explicit
      else ...[
        if (map) _context.hierarchy.commonTypeOf(keys, source, library: library),
        _context.hierarchy.commonTypeOf(values, source, library: library),
      ],
    ];
    if (arguments.contains(null)) {
      return null;
    }
    final types = project.languageTypes;
    final contract = list
        ? types.list
        : map
        ? types.map
        : types.set;
    return contract?.instantiate(arguments.cast<TypeUse>());
  }

  TypeUse? record(
    RecordLiteral value,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) {
    final fields = <(String?, TypeUse)>[];
    for (final field in value.fields) {
      final type = _context.expression(field.fieldExpression, source, library: library);

      if (type == null) {
        return null;
      }

      fields.add((field is RecordLiteralNamedField ? field.name.lexeme : null, type));
    }

    return TypeUse.record(fields: fields, source: source, library: library);
  }
}
