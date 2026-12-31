import 'package:heimdall_test/heimdall_test.dart';

/// Relationship queries for imported members.
extension HeimdallMemberRelationshipsExtension on HeimdallMember {
  /// Internal relation check over this individual field variable.
  bool fieldMatchesMethod(String methodName, Set<String> Function(HeimdallMember) names) {
    if (!isField || isStatic) {
      return false;
    }

    for (final method in owner.members) {
      if (!method.isMethod || method.isStatic || method.name != methodName || (method.node as MethodDeclaration).isSetter) {
        continue;
      }

      if (names(method).contains(name)) {
        return true;
      }
    }

    return false;
  }
}
