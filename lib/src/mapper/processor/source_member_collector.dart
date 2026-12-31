import 'package:heimdall_test/heimdall_test.dart';

/// Creates canonical children when the owning model first requests them.
final class SourceMemberCollector {
  /// Creates a stateless ownership collector.
  const SourceMemberCollector();

  /// Top-level declarations keep their original syntax and source owner.
  List<HeimdallDeclaration> collectDeclarations(HeimdallSourceFile source) {
    return List.unmodifiable([
      for (final node in source.unit.declarations) HeimdallDeclaration.imported(node, source),
    ]);
  }

  /// Fields have one model per variable; executable members have one per node.
  List<HeimdallMember> collectMembers(HeimdallDeclaration declaration) {
    final members = <HeimdallMember>[];

    for (final node in declaration.syntaxMembers) {
      if (node is FieldDeclaration) {
        for (final variable in node.fields.variables) {
          members.add(HeimdallMember.imported(node, declaration, variable));
        }
      } else {
        members.add(HeimdallMember.imported(node, declaration, null));
      }
    }

    return List.unmodifiable(members);
  }
}
