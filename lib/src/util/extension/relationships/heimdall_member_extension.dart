import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/field_declaration_extension.dart';

/// Relationship queries for imported members.
extension HeimdallMemberRelationshipsExtension on HeimdallMember {
  /// Internal relation check over this individual field variable.
  bool fieldMatchesMethod(HeimdallProject project, String methodName, {required bool returnedList, bool everyReturn = false}) => switch (node) {
    final FieldDeclaration field =>
      variable != null &&
          !field.missingVariablesInMethod(project, methodName, returnedList: returnedList, everyReturn: everyReturn).contains(variable),
    _ => false,
  };
}
