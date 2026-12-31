import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

typedef _ParameterQuery = Iterable<FormalParameter> Function(Iterable<HeimdallDeclaration>, HeimdallProject);

_ParameterQuery _named(String typeName, TypeResolution resolution, String? fromPackage) =>
    (declarations, project) => ParameterTypeProcessor.matchingDeclarationParameters(
      declarations,
      typeName,
      project,
      resolution: resolution,
      fromPackage: fromPackage,
    );

_ParameterQuery _assignable(String typeName, bool allowDynamicDowncast, TypeResolution resolution, String? fromPackage) =>
    (declarations, project) => ParameterTypeProcessor.matchingAssignableParameters(
      declarations,
      typeName,
      project,
      resolution: resolution,
      fromPackage: fromPackage,
      allowDynamicDowncast: allowDynamicDowncast,
    );

/// Shared parameter name predicate for files and declarations.
HeimdallPredicate<T> parameterTypeNamePredicate<T extends Object>(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
  bool prohibited = false,
}) => _predicate(
  'type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  _named(typeName, resolution, fromPackage),
  prohibited,
);

/// Shared parameter name condition for files and declarations.
HeimdallCondition<T> parameterTypeNameCondition<T extends Object>(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
  bool prohibited = false,
}) => _condition(
  'type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  'type $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  _named(typeName, resolution, fromPackage),
  prohibited,
);

/// Tests parameter compatibility using the declaration's library scope.
HeimdallPredicate<T> parameterAssignableToPredicate<T extends Object>(
  String typeName, {
  required bool allowDynamicDowncast,
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool prohibited = false,
}) => _predicate(
  'assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  _assignable(typeName, allowDynamicDowncast, resolution, fromPackage),
  prohibited,
);

/// Reports compatible parameters at their original source locations.
HeimdallCondition<T> parameterAssignableToCondition<T extends Object>(
  String typeName, {
  required bool allowDynamicDowncast,
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool prohibited = false,
}) => _condition(
  'assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  'assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  _assignable(typeName, allowDynamicDowncast, resolution, fromPackage),
  prohibited,
);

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
