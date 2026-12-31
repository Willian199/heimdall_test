import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_findings.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/heimdall_validation_info.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';

/// Creates a predicate that applies [test] to a member's declared field type name.
HeimdallPredicate<HeimdallMember> memberDeclaredTypeNamePredicate(
  String description,
  bool Function(String typeName) test, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    description,
    (item, project) {
      return item.signatureTypeMatches(project, test, field: true, resolution: resolution, fromPackage: fromPackage);
    },
  );
}

/// Creates a predicate that rejects matching declared field type names.
HeimdallPredicate<HeimdallMember> memberDoesNotHaveDeclaredTypeNamePredicate(
  String description,
  bool Function(String typeName) test, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not $description',
    (item, project) {
      return !item.signatureTypeMatches(project, test, field: true, resolution: resolution, fromPackage: fromPackage);
    },
  );
}

/// Creates a condition that applies [test] to a member's declared field type name.
HeimdallCondition<HeimdallMember> memberDeclaredTypeNameCondition(
  String description,
  bool Function(String typeName) test, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition(description, (item, project) {
    if (item.signatureTypeMatches(project, test, field: true, resolution: resolution, fromPackage: fromPackage)) {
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
  bool Function(String typeName) test, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    description,
    (item, project) {
      return item.signatureTypeMatches(project, test, field: true, resolution: resolution, fromPackage: fromPackage);
    },
  );
}

/// Returns whether a field's declared type is assignable to [typeName].
bool memberDeclaredTypeIsAssignableTo(
  HeimdallMember member,
  String typeName,
  HeimdallProject project, {
  bool allowDynamicDowncast = true,
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) => member.signatureAssignableTo(
  project,
  typeName,
  field: true,
  resolution: resolution,
  fromPackage: fromPackage,
  allowDynamicDowncast: allowDynamicDowncast,
);
