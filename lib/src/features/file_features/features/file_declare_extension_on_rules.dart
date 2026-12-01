import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/heimdall_source_file_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for extension declaration rules.
extension FileDeclareExtensionOnPredicateRules on FilePredicateBuilder {
  /// Selects files that declare an extension on [extendedType].
  FilePredicateBuilder declareExtensionOn(String extendedType, {bool strictNullability = false}) {
    return satisfy(_fileDeclaresExtensionOn(extendedType, strictNullability: strictNullability));
  }

  /// Selects files that do not declare an extension on [extendedType].
  FilePredicateBuilder notDeclareExtensionOn(String extendedType, {bool strictNullability = false}) {
    return satisfy(_fileDoesNotDeclareExtensionOn(extendedType, strictNullability: strictNullability));
  }

  /// Selects files that declare extensions on every type in [extendedTypes].
  FilePredicateBuilder declareAllExtensionsOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _fileDeclaresExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extensions on all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare an extension on at least one type in [extendedTypes].
  FilePredicateBuilder declareAnyExtensionOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _fileDeclaresExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extension on any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare no extensions on [extendedTypes].
  FilePredicateBuilder declareNoExtensionsOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _fileDeclaresExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extension on none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for extension declaration rules.
extension FileDeclareExtensionOnShouldRules on FileShouldBuilder {
  /// Requires matching files to declare an extension on [extendedType].
  HeimdallRule<HeimdallSourceFile> declareExtensionOn(String extendedType, {bool strictNullability = false}) {
    return satisfy(_fileShouldDeclareExtensionOn(extendedType, strictNullability: strictNullability));
  }

  /// Requires matching files to not declare an extension on [extendedType].
  HeimdallRule<HeimdallSourceFile> notDeclareExtensionOn(String extendedType, {bool strictNullability = false}) {
    return satisfy(_fileShouldNotDeclareExtensionOn(extendedType, strictNullability: strictNullability));
  }

  /// Requires matching files to declare extensions on every type in [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareAllExtensionsOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _fileShouldDeclareExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extensions on all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare an extension on at least one type in [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareAnyExtensionOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _fileShouldDeclareExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extension on any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare no extensions on [extendedTypes].
  HeimdallRule<HeimdallSourceFile> declareNoExtensionsOn(Iterable<String> extendedTypes, {bool strictNullability = false}) {
    final typeList = extendedTypes.toNonEmptyList('extendedTypes');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _fileShouldDeclareExtensionOn(value, strictNullability: strictNullability)),
        description: 'declare extension on none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallSourceFile> _fileShouldDeclareExtensionOn(String extendedType, {bool strictNullability = false}) {
  return HeimdallCondition('declare extension on $extendedType', (item, _) {
    final findings = _declaresExtensionOn(item, extendedType, strictNullability: strictNullability)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.absolutePath,
              message: 'does not declare extension on $extendedType',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallSourceFile> _fileDeclaresExtensionOn(String extendedType, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'declare extension on $extendedType',
    (item, _) => _declaresExtensionOn(item, extendedType, strictNullability: strictNullability),
  );
}

bool _declaresExtensionOn(HeimdallSourceFile item, String extendedType, {required bool strictNullability}) {
  return item.extensionDeclarations.any(
    (declaration) => _extensionOnType(declaration)?.matchesTypeName(extendedType, strictNullability: strictNullability) ?? false,
  );
}

HeimdallCondition<HeimdallSourceFile> _fileShouldNotDeclareExtensionOn(String extendedType, {bool strictNullability = false}) {
  return HeimdallCondition('not declare extension on $extendedType', (item, _) {
    final findings = item.extensionDeclarations
        .where((declaration) => _extensionOnType(declaration)?.matchesTypeName(extendedType, strictNullability: strictNullability) ?? false)
        .map(
          (declaration) =>
              item.nodeFinding(declaration, 'declares forbidden extension on $extendedType', offset: declaration.onClause?.extendedType.offset),
        )
        .toList();
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallSourceFile> _fileDoesNotDeclareExtensionOn(String extendedType, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not declare extension on $extendedType',
    (item, _) => !item.extensionDeclarations.any(
      (declaration) => _extensionOnType(declaration)?.matchesTypeName(extendedType, strictNullability: strictNullability) ?? false,
    ),
  );
}

String? _extensionOnType(ExtensionDeclaration declaration) {
  return declaration.onClause?.extendedType.toSource();
}
