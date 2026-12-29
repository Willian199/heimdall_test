import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/static_method_query.dart';
import 'package:heimdall_test/src/util/extension/calls/ast_node_extension.dart';

/// Predicate-side DSL for static method invocation rules.
extension FileCallStaticMethodPredicateRules on FilePredicateBuilder {
  /// Selects files that call [methodName] on [targetType].
  FilePredicateBuilder callStaticMethod(String targetType, String methodName) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName]).matches);
  }

  /// Selects files that do not call [methodName] on [targetType].
  FilePredicateBuilder notCallStaticMethod(
    String targetType,
    String methodName,
  ) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName]).doesNotMatch);
  }

  /// Selects files that call every method in [methodNames] on [targetType].
  FilePredicateBuilder callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.allOf(checks, description: 'call all static methods ${methodList.join(', ')} on $targetType'),
      ),
    );
  }

  /// Selects files that call at least one method in [methodNames] on [targetType].
  FilePredicateBuilder callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.anyOf(checks, description: 'call any static method ${methodList.join(', ')} on $targetType'),
        firstMatchOnly: true,
      ),
    );
  }

  /// Selects files that call no methods in [methodNames] on [targetType].
  FilePredicateBuilder callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).predicate(
        (checks) => HeimdallPredicate.noneOf(checks, description: 'call no static methods ${methodList.join(', ')} on $targetType'),
        firstMatchOnly: true,
      ),
    );
  }
}

/// Condition-side DSL for static method invocation rules.
extension FileCallStaticMethodShouldRules on FileShouldBuilder {
  /// Requires matching files to call [methodName] on [targetType].
  HeimdallRule<HeimdallSourceFile> callStaticMethod(
    String targetType,
    String methodName,
  ) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName]).requireMatch);
  }

  /// Requires matching files to not call [methodName] on [targetType].
  HeimdallRule<HeimdallSourceFile> notCallStaticMethod(
    String targetType,
    String methodName,
  ) {
    return satisfy(_fileShouldNotCallStaticMethod(targetType, methodName));
  }

  /// Requires matching files to call every method in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).condition(
        'call all static methods ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.allOf(checks, description: description),
      ),
    );
  }

  /// Requires matching files to call at least one method in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).anyCondition(
        'call any static method ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.anyOf(checks, description: description),
      ),
    );
  }

  /// Requires matching files to call no methods in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames,
  ) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList).condition(
        'call no static methods ${methodList.join(', ')} on $targetType',
        (checks, description) => HeimdallCondition.noneOf(checks, description: description),
        prohibited: true,
      ),
    );
  }
}

HeimdallCondition<HeimdallSourceFile> _fileShouldNotCallStaticMethod(
  String targetType,
  String methodName,
) {
  return HeimdallCondition('not call static method $targetType.$methodName', (item, project) {
    final findings = [
      for (final (_, invocation) in staticMethodCalls(item, project, targetType, {methodName}))
        item.nodeFinding(
          invocation,
          'calls forbidden static method $targetType.$methodName',
          offset: invocation.staticMethodInvocationNameOffset,
        ),
    ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
