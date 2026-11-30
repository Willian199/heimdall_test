import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/field_declaration_extension.dart';

/// Relationship queries for imported members.
extension HeimdallMemberRelationshipsExtension on HeimdallMember {
  /// Internal relation check over every variable in a field declaration.
  bool fieldMatchesMethod(HeimdallProject project, String methodName, {required bool returnedList, bool everyReturn = false}) => switch (node) {
    final FieldDeclaration field => field.missingVariablesInMethod(project, methodName, returnedList: returnedList, everyReturn: everyReturn).isEmpty,
    _ => false,
  };
}
