import 'package:analyzer/dart/ast/ast.dart';

import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_project.dart';

import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Parameters queries for [ClassMember] nodes.
extension ClassMemberParametersExtension on ClassMember {
  /// Resolves an explicit, field-formal or super-formal parameter type name.
  String? resolvedParameterTypeName(FormalParameter parameter, HeimdallProject project) {
    final type = project.staticTypes.parameter(parameter, owner, member: this);
    if (type == null) {
      return null;
    }
    return type.annotation is GenericFunctionType ? 'Function${type.nullable ? '?' : ''}' : type.text;
  }

  /// Returns whether this node receives a parameter whose resolved type name satisfies [test].
  bool receivesResolvedParameterTypeNameWhere(
    HeimdallProject project,
    bool Function(String typeName) test,
  ) {
    return parameters.any((parameter) {
      final typeName = resolvedParameterTypeName(parameter, project);
      return typeName != null && test(typeName);
    });
  }

  /// Returns whether this node receives a parameter whose resolved type is assignable to [typeName].
  bool receivesParameterAssignableTo(
    HeimdallProject project,
    String typeName, {
    bool allowDynamicDowncast = true,
  }) {
    return parameters.any((parameter) {
      final actual = project.staticTypes.parameter(parameter, owner, member: this);

      if (actual == null) {
        return false;
      }

      return TypeAssignability.isAssignableTypeUse(actual, TypeUse.parse(typeName, owner), project, allowDynamicDowncast: allowDynamicDowncast);
    });
  }
}
