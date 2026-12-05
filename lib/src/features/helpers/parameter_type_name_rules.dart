import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/parameter_type_queries.dart';
import 'package:heimdall_test/src/util/extension/heimdall_source_file_extension.dart';

/// Shared parameter type predicate for file and declaration rule adapters.
HeimdallPredicate<T> parameterTypeNamePredicate<T extends Object>(String typeName, {required bool strictNullability, bool prohibited = false}) =>
    HeimdallPredicate('${prohibited ? 'not ' : ''}receive parameter type name $typeName', (subject, project) {
      final matches = _matchingParameters(subject, typeName, project, strictNullability: strictNullability).isNotEmpty;
      return prohibited ? !matches : matches;
    });

/// Shared condition retaining parameter locations for positive and inverted rules.
HeimdallCondition<T> parameterTypeNameCondition<T extends Object>(String typeName, {required bool strictNullability, bool prohibited = false}) =>
    HeimdallCondition('${prohibited ? 'not ' : ''}receive parameter type name $typeName', (subject, project) {
      final parameters = _matchingParameters(subject, typeName, project, strictNullability: strictNullability);
      final file = switch (subject) {
        HeimdallSourceFile() => subject,
        HeimdallDeclaration() => subject.file,
        _ => throw ArgumentError.value(subject, 'subject', 'Expected a file or declaration'),
      };
      return HeimdallFindings(
        subject: subject,
        passed: prohibited ? parameters.isEmpty : parameters.isNotEmpty,
        findings: [
          for (final parameter in parameters)
            file.nodeFinding(parameter, '${prohibited ? 'receives forbidden' : 'receives'} parameter type $typeName', offset: parameter.name?.offset),
          if (parameters.isEmpty) HeimdallValidationInfo(filePath: file.absolutePath, message: 'does not receive parameter type $typeName'),
        ],
      );
    });

List<FormalParameter> _matchingParameters(Object subject, String typeName, HeimdallProject project, {required bool strictNullability}) {
  final roots = switch (subject) {
    HeimdallSourceFile() => subject.declarations,
    HeimdallDeclaration() => [subject.node],
    _ => throw ArgumentError.value(subject, 'subject', 'Expected a file or declaration'),
  };
  return matchingParametersOfType(roots, typeName, project, strictNullability: strictNullability);
}
