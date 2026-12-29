import 'package:analyzer/dart/ast/ast.dart';

import 'package:heimdall_test/src/mapper/export.dart';

import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Parameter queries for [ClassMember] nodes.
extension ClassMemberParametersExtension on ClassMember {
  /// Resolves an explicit, field-formal or super-formal parameter type name.
  String? resolvedParameterTypeName(FormalParameter parameter, HeimdallProject project) {
    final types = project.staticTypes;
    return types.name(types.parameter(parameter, owner, member: this));
  }

  /// Uses the selected member's canonical parameters when available.
  Iterable<TypeUse> _parameterTypes(StaticTypeResolver types, HeimdallMember? model) sync* {
    assert(model == null || identical(model.node, this), 'The model must own this member.');
    final declaration = model?.owner;
    final source = declaration?.node ?? owner;
    for (final parameter in model?.parameters ?? parameters) {
      final type = types.parameter(parameter, source, member: this, owner: declaration);
      if (type != null) {
        yield type;
      }
    }
  }

  /// Returns whether a resolved parameter type name satisfies [test].
  bool receivesResolvedParameterTypeNameWhere(
    HeimdallProject project,
    bool Function(String typeName) test, {
    HeimdallMember? model,
  }) {
    final types = project.staticTypes;
    return _parameterTypes(types, model).map(types.name).whereType<String>().any(test);
  }

  /// Returns whether this node receives a parameter whose resolved type is assignable to [typeName].
  bool receivesParameterAssignableTo(
    HeimdallProject project,
    String typeName, {
    bool allowDynamicDowncast = true,
    HeimdallMember? model,
  }) {
    late final matches = TypeAssignability.queryMatcher(
      TypeUse.query(text: typeName, source: model?.owner.node ?? owner),
      project,
      allowDynamicDowncast: allowDynamicDowncast,
    );
    return _parameterTypes(project.staticTypes, model).any((actual) => matches(actual));
  }
}
