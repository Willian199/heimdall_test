import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/static_method_query.dart';
import 'package:heimdall_test/src/util/extension/calls/ast_node_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for static method invocation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileCallStaticMethodPredicateRules on FilePredicateBuilder {
  /// Selects files that call [methodName] on [targetType].
  FilePredicateBuilder callStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).matches);
  }

  /// Selects files that do not call [methodName] on [targetType].
  FilePredicateBuilder notCallStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).doesNotMatch);
  }

  /// Selects files that call every method in [methodNames] on [targetType].
  FilePredicateBuilder callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.allOf(
          checks,
          description: 'call all static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
      ),
    );
  }

  /// Selects files that call at least one method in [methodNames] on [targetType].
  FilePredicateBuilder callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.anyOf(
          checks,
          description: 'call any static method ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
        firstMatchOnly: true,
      ),
    );
  }

  /// Selects files that call no methods in [methodNames] on [targetType].
  FilePredicateBuilder callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).predicate(
        (checks) => HeimdallPredicate.noneOf(
          checks,
          description: 'call no static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
        firstMatchOnly: true,
      ),
    );
  }
}

/// Condition-side DSL for static method invocation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileCallStaticMethodShouldRules on FileShouldBuilder {
  /// Requires matching files to call [methodName] on [targetType].
  HeimdallRule<HeimdallSourceFile> callStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(staticMethodQuery<HeimdallSourceFile>(targetType, [methodName], resolution: resolution, fromPackage: fromPackage).requireMatch);
  }

  /// Requires matching files to not call [methodName] on [targetType].
  HeimdallRule<HeimdallSourceFile> notCallStaticMethod(
    String targetType,
    String methodName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_fileShouldNotCallStaticMethod(targetType, methodName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching files to call every method in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callAllStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).condition(
        'call all static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.allOf(checks, description: description),
      ),
    );
  }

  /// Requires matching files to call at least one method in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callAnyStaticMethod(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).anyCondition(
        'call any static method ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.anyOf(checks, description: description),
      ),
    );
  }

  /// Requires matching files to call no methods in [methodNames] on [targetType].
  HeimdallRule<HeimdallSourceFile> callNoStaticMethods(
    String targetType,
    Iterable<String> methodNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final methodList = methodNames.toNonEmptyList('methodNames');
    return satisfy(
      staticMethodQuery<HeimdallSourceFile>(targetType, methodList, resolution: resolution, fromPackage: fromPackage).condition(
        'call no static methods ${methodList.join(', ')} on $targetType'.withPackageOrigin(fromPackage, resolution: resolution),
        (checks, description) => HeimdallCondition.noneOf(checks, description: description),
        prohibited: true,
      ),
    );
  }
}

HeimdallCondition<HeimdallSourceFile> _fileShouldNotCallStaticMethod(
  String targetType,
  String methodName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('not call static method $targetType.$methodName'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = [
      for (final (_, invocation) in staticMethodCalls(item, project, targetType, {methodName}, resolution: resolution, fromPackage: fromPackage))
        item.nodeFinding(
          invocation,
          'calls forbidden static method $targetType.$methodName'.withPackageOrigin(fromPackage, resolution: resolution),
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
