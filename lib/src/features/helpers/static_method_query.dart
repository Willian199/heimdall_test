import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/name_query.dart';
import 'package:heimdall_test/src/util/extension/calls/ast_node_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Shares the same invocation match across file and member rules.
NameQuery<T> staticMethodQuery<T extends Object>(String target, List<String> methods, {TypeResolution? resolution, String? fromPackage}) =>
    NameQuery<T>(
      methods,
      label: (name) => 'call static method $target.$name'.withPackageOrigin(fromPackage, resolution: resolution),
      scan: (subject, project, requested, {required firstMatchOnly}) {
        final found = <String>{};
        for (final (name, _) in staticMethodCalls(
          subject,
          project,
          target,
          requested,
          found: found,
          resolution: resolution,
          fromPackage: fromPackage,
        )) {
          found.add(name);
          if (firstMatchOnly || found.length == requested.length) {
            break;
          }
        }
        return found;
      },
      missing: (subject, name) {
        final message = 'does not call static method $target.$name'.withPackageOrigin(fromPackage, resolution: resolution);
        return switch (subject) {
          HeimdallMember() => HeimdallValidationInfo(
            filePath: subject.sourcePath,
            line: subject.line,
            message: '${subject.ownerName}.${subject.name} $message',
          ),
          HeimdallSourceFile() => HeimdallValidationInfo(filePath: subject.absolutePath, message: message),
          _ => throw ArgumentError.value(subject, 'subject'),
        };
      },
    );

Iterable<(HeimdallDeclaration, Iterable<Expression>)> _scopes(Object subject) sync* {
  switch (subject) {
    case HeimdallMember():
      yield (subject.owner, subject.executableExpressions);
    case HeimdallSourceFile():
      for (final declaration in subject.members) {
        yield (declaration, declaration.expressions);
      }
    default:
      throw ArgumentError.value(subject, 'subject');
  }
}

/// Yields every requested occurrence with its original node for diagnostics.
Iterable<(String, Expression)> staticMethodCalls(
  Object subject,
  HeimdallProject project,
  String target,
  Set<String> requested, {
  Set<String>? found,
  TypeResolution? resolution,
  String? fromPackage,
}) sync* {
  for (final (owner, expressions) in _scopes(subject)) {
    for (final expression in expressions) {
      final name = expression.matchingStaticMethod(target, requested, project, owner, found: found, resolution: resolution, fromPackage: fromPackage);
      if (name != null) {
        yield (name, expression);
      }
    }
  }
}
