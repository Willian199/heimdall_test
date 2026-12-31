import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/mapper_processing/relationships.dart' as native;

void main() {
  const root = 'test/code_fixtures/mapper_processing';

  group('returned constructor parameters', () {
    final project = const HeimdallFileImporter(useCache: false).importPath(root);

    test('fixtures compile and distinguish forwarding from discarded values', () {
      expect(native.StaticCopy(name: 'old').copyWith(name: 'new').name, 'fixed');
      expect(native.DefaultCopy(name: 'old').copyWith(name: 'new').name, 'new');
      expect(native.NamedCopy.named(name: 'old').copyWith(name: 'new').name, 'new');
      expect(native.ExplicitNamedCopy.named(name: 'old').copyWith(name: 'new').name, 'new');
      expect(native.FactoryCopy.named(name: 'old').copyWith(name: 'new').name, 'new');
    });

    for (final owner in ['StaticCopy', 'ShadowedCopy', 'PartialCopy']) {
      test('rejects forwarding through $owner', () {
        final report = Heimdall.fields()
            .that()
            .areDeclaredInClassesThat(HeimdallPredicate('are $owner', (item, _) => item.name == owner))
            .should()
            .passMatchingParameterToReturnedConstructorIn('copyWith')
            .check(project);
        expect(report.checkedCount, 1);
        expect(report.findings, hasLength(1));
      });
    }

    for (final owner in ['DefaultCopy', 'NamedCopy', 'ExplicitNamedCopy', 'FactoryCopy']) {
      test('accepts forwarding through $owner', () {
        final report = Heimdall.fields()
            .that()
            .areDeclaredInClassesThat(HeimdallPredicate('are $owner', (item, _) => item.name == owner))
            .should()
            .passMatchingParameterToReturnedConstructorIn('copyWith')
            .check(project);
        expect(report.checkedCount, 1);
        report.assertNoFindings();
      });
    }
  });

  group('flow promotions', () {
    final project = const HeimdallFileImporter(useCache: false).importPath(root);
    final file = project.fileByRelativePath('promotions.dart')!;

    for (final scenario in [
      (method: 'conditionWrite', expected: 'Object'),
      (method: 'conditionWriteBeforeGuard', expected: 'Target'),
      (method: 'closureShadow', expected: 'Target'),
      (method: 'blockShadow', expected: 'Target'),
      (method: 'sameBindingWrite', expected: 'Object'),
      (method: 'capturedWrite', expected: 'Object'),
      (method: 'unchanged', expected: 'Target'),
    ]) {
      test('uses the correct binding and evaluation order in ${scenario.method}', () {
        final method = file.topLevelFunctions.singleWhere((node) => node.name.lexeme == scenario.method);
        final reference = file
            .expressionsInDeclaration(method)
            .whereType<SimpleIdentifier>()
            .singleWhere(
              (node) => node.name == 'value' && node.parent is MethodInvocation,
            );
        final binding = method.functionExpression.parameters!.parameters.first;
        expect(file.flowPromotions.promotedType(reference, 'Object', binding).name, scenario.expected);
      });
    }

    test('keeps lazy results immutable and isolated between snapshots', () {
      final second = const HeimdallFileImporter(useCache: false).importPath(root);
      expect(project.parseErrors, isEmpty);
      expect(file.expressions, same(file.expressions));
      expect(file.promotionWrites, same(file.promotionWrites));
      expect(file.flowPromotions, isNot(same(file.flowPromotions)));
      expect(file.flowPromotions, isNot(same(second.fileByRelativePath('promotions.dart')!.flowPromotions)));
      final node = project.methods.singleWhere((node) => node.ownerName == 'DefaultCopy');
      final member = project.memberOf(node);
      expect(member.forwardedConstructorFieldNames, same(member.forwardedConstructorFieldNames));
      expect(member.forwardedConstructorFieldNames, {'name'});
      expect(member.forwardedConstructorFieldNames.clear, throwsUnsupportedError);
      expect(member.executableExpressions.clear, throwsUnsupportedError);
    });
  });

  group('promoted extension dependency edges', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('$root/architecture');

    for (final scenario in [
      (file: 'condition_write.dart', expected: 0),
      (file: 'shadowed_write.dart', expected: 1),
      (file: 'same_binding_write.dart', expected: 0),
      (file: 'valid_guard.dart', expected: 1),
    ]) {
      test('resolves the extension dependency in ${scenario.file}', () {
        final report = Heimdall.layers()
            .layer('A')
            .definedBy(['features/a/${scenario.file}'])
            .layer('B')
            .definedBy(['features/b/**'])
            .layer('C')
            .definedBy(['features/c/**'])
            .whereLayer('A')
            .mayOnlyAccessLayers(['C'])
            .consideringOnlyDependenciesInLayers()
            .asRule()
            .check(project);
        expect(project.parseErrors, isEmpty);
        expect(report.findings, hasLength(scenario.expected));
      });
    }
  });
}
