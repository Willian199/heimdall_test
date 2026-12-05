import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_findings.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/heimdall_validation_info.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_project.dart';
import 'package:heimdall_test/src/util/analysis/member_type_queries.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Creates a predicate that applies [test] to a member's declared field type name.
HeimdallPredicate<HeimdallMember> memberDeclaredTypeNamePredicate(
  String description,
  bool Function(String typeName) test,
) {
  return HeimdallPredicate(
    description,
    (item, project) {
      final typeName = item.resolvedFieldTypeName(project);
      return typeName != null && test(typeName);
    },
  );
}

/// Creates a predicate that rejects matching declared field type names.
HeimdallPredicate<HeimdallMember> memberDoesNotHaveDeclaredTypeNamePredicate(
  String description,
  bool Function(String typeName) test,
) {
  return HeimdallPredicate(
    'not $description',
    (item, project) {
      final typeName = item.resolvedFieldTypeName(project);
      return typeName == null || !test(typeName);
    },
  );
}

/// Creates a condition that applies [test] to a member's declared field type name.
HeimdallCondition<HeimdallMember> memberDeclaredTypeNameCondition(
  String description,
  bool Function(String typeName) test,
) {
  return HeimdallCondition(description, (item, project) {
    final typeName = item.resolvedFieldTypeName(project);
    if (typeName != null && test(typeName)) {
      return HeimdallFindings(
        subject: item,
        passed: true,
      );
    }

    return HeimdallFindings(
      subject: item,
      passed: false,
      findings: [
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          column: item.location.columnNumber,
          message: '${item.ownerName}.${item.name} should $description',
        ),
      ],
    );
  });
}

/// Creates a condition that fails when a declared field type name matches [test].
HeimdallCondition<HeimdallMember> memberMustNotHaveDeclaredTypeNameCondition(
  String description,
  bool Function(String typeName) test,
) {
  return prohibitedMemberCondition(
    description,
    (item, project) {
      final typeName = item.resolvedFieldTypeName(project);
      return typeName != null && test(typeName);
    },
  );
}

/// Returns whether a field's declared type is assignable to [typeName].
bool memberDeclaredTypeIsAssignableTo(
  HeimdallMember member,
  String typeName,
  HeimdallProject project, {
  bool allowDynamicDowncast = true,
}) {
  final actual = project.staticTypes.field(member);
  if (actual == null) {
    return false;
  }

  return TypeAssignability.isAssignableTypeUse(
    actual,
    TypeUse.parse(typeName, member.owner),
    project,
    allowDynamicDowncast: allowDynamicDowncast,
  );
}
