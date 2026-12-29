import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/model/reference_library.dart';
import 'package:heimdall_test/src/util/extension/type_annotation_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Written generic arguments retaining complete nested type signatures.
extension TypeArgumentListExtension on TypeArgumentList? {
  /// Instantiates written arguments in the namespace of the source declaration.
  List<TypeUse> scopedTypes(CompilationUnitMember source, {ReferenceLibrary? library}) {
    return [
      for (final annotation in this?.arguments ?? <TypeAnnotation>[])
        TypeUse.fromAnnotation(annotation: annotation, source: source, library: library),
    ];
  }

  /// The argument list, or an empty string when no arguments were written.
  /// Returns `null` when an argument cannot be represented as a type name.
  String? get signatureTypeArguments {
    final list = this;

    if (list == null) {
      return '';
    }

    final names = <String>[];
    for (final type in list.arguments) {
      final name = type.signatureTypeName;
      if (name == null) {
        return null;
      }
      names.add(name);
    }

    return '<${names.join(', ')}>';
  }
}
