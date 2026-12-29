import 'package:heimdall_test/heimdall_test.dart';

typedef _ParameterQuery = Iterable<FormalParameter> Function(Iterable<HeimdallDeclaration>, HeimdallProject);

_ParameterQuery _named(String typeName, bool strictNullability) =>
    (declarations, project) =>
        ParameterTypeProcessor.matchingDeclarationParameters(declarations, typeName, project, strictNullability: strictNullability);

_ParameterQuery _assignable(String typeName, bool allowDynamicDowncast) =>
    (declarations, project) =>
        ParameterTypeProcessor.matchingAssignableParameters(declarations, typeName, project, allowDynamicDowncast: allowDynamicDowncast);

/// Shared parameter name predicate for files and declarations.
HeimdallPredicate<T> parameterTypeNamePredicate<T extends Object>(String typeName, {required bool strictNullability, bool prohibited = false}) =>
    _predicate('type name $typeName', _named(typeName, strictNullability), prohibited);

/// Shared parameter name condition for files and declarations.
HeimdallCondition<T> parameterTypeNameCondition<T extends Object>(String typeName, {required bool strictNullability, bool prohibited = false}) =>
    _condition('type name $typeName', 'type $typeName', _named(typeName, strictNullability), prohibited);

/// Tests parameter compatibility using the declaration's library scope.
HeimdallPredicate<T> parameterAssignableToPredicate<T extends Object>(
  String typeName, {
  required bool allowDynamicDowncast,
  bool prohibited = false,
}) => _predicate('assignable to $typeName', _assignable(typeName, allowDynamicDowncast), prohibited);

/// Reports compatible parameters at their original source locations.
HeimdallCondition<T> parameterAssignableToCondition<T extends Object>(
  String typeName, {
  required bool allowDynamicDowncast,
  bool prohibited = false,
}) => _condition('assignable to $typeName', 'assignable to $typeName', _assignable(typeName, allowDynamicDowncast), prohibited);

HeimdallPredicate<T> _predicate<T extends Object>(String description, _ParameterQuery query, bool prohibited) {
  return HeimdallPredicate('${prohibited ? 'not ' : ''}receive parameter $description', (subject, project) {
    final matches = query(_declarationsOf(subject), project).isNotEmpty;
    return prohibited ? !matches : matches;
  });
}

HeimdallCondition<T> _condition<T extends Object>(String description, String detail, _ParameterQuery query, bool prohibited) {
  return HeimdallCondition('${prohibited ? 'not ' : ''}receive parameter $description', (subject, project) {
    final parameters = query(_declarationsOf(subject), project).toList(growable: false);

    final file = switch (subject) {
      HeimdallSourceFile() => subject,
      HeimdallDeclaration() => subject.unit,
      _ => throw ArgumentError.value(subject, 'subject', 'Expected a file or declaration'),
    };

    final message = '${prohibited ? 'receives forbidden' : 'receives'} parameter $detail';
    final findings = [
      for (final parameter in parameters) file.nodeFinding(parameter, message, offset: parameter.name?.offset),
      if (parameters.isEmpty) HeimdallValidationInfo(filePath: file.absolutePath, message: 'does not receive parameter $detail'),
    ];

    return HeimdallFindings(
      subject: subject,
      passed: prohibited ? parameters.isEmpty : parameters.isNotEmpty,
      findings: findings,
    );
  });
}

Iterable<HeimdallDeclaration> _declarationsOf(Object subject) {
  return switch (subject) {
    HeimdallSourceFile() => subject.members,
    HeimdallDeclaration() => [subject],
    _ => throw ArgumentError.value(subject, 'subject', 'Expected a file or declaration'),
  };
}
