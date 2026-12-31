import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/extension_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for extension declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileDeclareExtensionOnPredicateRules on FilePredicateBuilder {
  /// Selects files that declare an extension on [extendedType].
  FilePredicateBuilder declareExtensionOn(String extendedType, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_fileDeclaresExtensionOn(extendedType, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects files that do not declare an extension on [extendedType].
  FilePredicateBuilder notDeclareExtensionOn(String extendedType, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      _fileDoesNotDeclareExtensionOn(extendedType, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects files that declare extensions on every type in [extendedTypes].
  FilePredicateBuilder declareAllExtensionsOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map(
          (value) => _fileDeclaresExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extensions on all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects files that declare an extension on at least one type in [extendedTypes].
  FilePredicateBuilder declareAnyExtensionOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map(
          (value) => _fileDeclaresExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extension on any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects files that declare no extensions on [extendedTypes].
  FilePredicateBuilder declareNoExtensionsOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map(
          (value) => _fileDeclaresExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extension on none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for extension declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension FileDeclareExtensionOnShouldRules on FileShouldBuilder {
  /// Requires matching files to declare an extension on [extendedType].
  HeimdallRule<HeimdallSourceFile> declareExtensionOn(
    String extendedType, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      _fileShouldDeclareExtensionOn(extendedType, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires matching files to not declare an extension on [extendedType].
  HeimdallRule<HeimdallSourceFile> notDeclareExtensionOn(
    String extendedType, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      _fileShouldNotDeclareExtensionOn(extendedType, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires matching files to declare extensions on every type in [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareAllExtensionsOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map(
          (value) => _fileShouldDeclareExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extensions on all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching files to declare an extension on at least one type in [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareAnyExtensionOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map(
          (value) => _fileShouldDeclareExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extension on any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching files to declare no extensions on [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareNoExtensionsOn(
    Iterable<String> extendedTypes, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map(
          (value) => _fileShouldDeclareExtensionOn(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'declare extension on none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallSourceFile> _fileShouldDeclareExtensionOn(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('declare extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = _declaresExtensionOn(item, project, extendedType, resolution: resolution, fromPackage: fromPackage)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.absolutePath,
              message: 'does not declare extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallSourceFile> _fileDeclaresExtensionOn(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'declare extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _declaresExtensionOn(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
  );
}

bool _declaresExtensionOn(
  HeimdallSourceFile item,
  HeimdallProject project,
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return item.extensionDeclarations.any(
    (declaration) => declaration.matchesExtendedType(project, extendedType, resolution: resolution, fromPackage: fromPackage),
  );
}

HeimdallCondition<HeimdallSourceFile> _fileShouldNotDeclareExtensionOn(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('not declare extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = item.extensionDeclarations
        .where((declaration) => declaration.matchesExtendedType(project, extendedType, resolution: resolution, fromPackage: fromPackage))
        .map(
          (declaration) => item.nodeFinding(
            declaration,
            'declares forbidden extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
            offset: declaration.onClause?.extendedType.offset,
          ),
        )
        .toList();
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallSourceFile> _fileDoesNotDeclareExtensionOn(
  String extendedType, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not declare extension on $extendedType'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !_declaresExtensionOn(item, project, extendedType, resolution: resolution, fromPackage: fromPackage),
  );
}
