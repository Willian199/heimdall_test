import 'package:heimdall_test/heimdall_test.dart';

/// Creates a predicate that accepts classes declaring a matching constructor.
HeimdallPredicate<HeimdallDeclaration> classHasConstructorName(String description, bool Function(String name) test) {
  return HeimdallPredicate(
    'have constructor name that $description',
    (item, _) => _matchingConstructors(item, test).isNotEmpty,
  );
}

/// Creates a predicate that accepts classes with no matching constructor.
HeimdallPredicate<HeimdallDeclaration> classDoesNotHaveConstructorName(String description, bool Function(String name) test) {
  return HeimdallPredicate(
    'not have constructor name that $description',
    (item, project) => _matchingConstructors(item, test).isEmpty,
  );
}

/// Creates a condition requiring classes to declare a matching constructor.
HeimdallCondition<HeimdallDeclaration> classShouldHaveConstructorName(String nameDescription, bool Function(String name) test) {
  final description = 'have constructor name that $nameDescription';
  return HeimdallCondition(description, (item, project) {
    final matchingConstructor = _matchingConstructors(item, test).firstOrNull;
    final findings = matchingConstructor != null
        ? [
            item.unit.nodeFinding(
              matchingConstructor.node,
              '${item.name} declares matching constructor ${matchingConstructor.name}',
              offset: matchingConstructor.nameOffset ?? matchingConstructor.node.offset,
            ),
          ]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} does not declare a matching constructor',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: matchingConstructor != null,
      findings: findings,
    );
  });
}

/// Creates a condition prohibiting classes from declaring a matching constructor.
HeimdallCondition<HeimdallDeclaration> classShouldNotHaveConstructorName(String nameDescription, bool Function(String name) test) {
  final description = 'not have constructor name that $nameDescription';

  return HeimdallCondition(description, (item, project) {
    final findings = [
      for (final constructor in _matchingConstructors(item, test))
        item.unit.nodeFinding(
          constructor.node,
          '${item.name} declares prohibited constructor ${constructor.name}',
          offset: constructor.nameOffset ?? constructor.node.offset,
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

Iterable<WrittenConstructor> _matchingConstructors(
  HeimdallDeclaration item,
  bool Function(String name) test,
) {
  return item.writtenConstructors.where((constructor) => test(constructor.name));
}
