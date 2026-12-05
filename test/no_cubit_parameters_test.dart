import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('nenhum arquivo da biblioteca recebe Cubit por parametro', () {
    final project = const HeimdallFileImporter(useCache: false).importPath();

    Heimdall.noFiles().should().receiveParameterTypeName('Cubit').check(project).assertNoFindings();
  });

  final fixtures = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/cubit_parameters');
  const violations = {
    'plain.dart',
    'nullable.dart',
    'generic.dart',
    'nullable_generic.dart',
    'constructor.dart',
    'super_parameter.dart',
    'method.dart',
    'closure.dart',
    'prefixed.dart',
    'extension_type.dart',
  };

  test('fixtures parse', () {
    Heimdall.code().shouldParse().check(fixtures).assertNoFindings();
  });

  test('acusa todo Cubit por tipo, com ou sem nullable e genericos', () {
    final report = Heimdall.noFiles().should().receiveParameterTypeName('Cubit').check(fixtures);
    expect(report.findings, hasLength(violations.length));
    expect(report.findings.map((finding) => finding.filePath!.replaceAll(r'\', '/').split('/').last).toSet(), violations);
    for (final finding in report.findings) {
      expect(finding.message, contains('Cubit'));
      expect(finding.line, isNotNull);
      expect(finding.column, isNotNull);
    }
  });

  for (final file in violations) {
    test('a regra reprova $file sem depender do nome do parametro', () {
      final report = Heimdall.noFiles().that().haveName(file).should().receiveParameterTypeName('Cubit').check(fixtures);
      expect(report.checkedCount, 1);
      expect(report.findings, hasLength(1));
      expect(report.assertNoFindings, throwsStateError);
    });
  }

  test('permite nomes parecidos, campos e retornos que nao sao parametros', () {
    Heimdall.noFiles().that().haveName('clean.dart').should().receiveParameterTypeName('Cubit').check(fixtures).assertNoFindings();
  });

  test('a condicao negativa e a selecao por tipo encontram os mesmos arquivos', () {
    final negative = Heimdall.files().should().notReceiveParameterTypeName('Cubit').check(fixtures);
    expect(negative.findings, hasLength(violations.length));
    final selected = Heimdall.files().that().receiveParameterTypeName('Cubit').should().receiveParameterTypeName('Cubit').check(fixtures);
    expect(selected.checkedCount, violations.length);
    selected.assertNoFindings();
  });

  test('a consulta com argumentos verifica genericos e nullability recursiva', () {
    final file = Heimdall.files().that().haveName('nullable_generic.dart');
    file.should().receiveParameterTypeName('Cubit<List<int>>').check(fixtures).assertNoFindings();
    file.should().notReceiveParameterTypeName('Cubit<List<String>>').check(fixtures).assertNoFindings();
    file.should().notReceiveParameterTypeName('Cubit<List<int>>', strictNullability: true).check(fixtures).assertNoFindings();
    file.should().receiveParameterTypeName('Cubit<List<int?>?>?', strictNullability: true).check(fixtures).assertNoFindings();
  });

  test('variantes de listas preservam a mesma comparacao', () {
    final file = Heimdall.files().that().haveName('nullable_generic.dart');
    file.should().receiveParameterTypeNameAnyOf(['Missing', 'Cubit<List<int>>']).check(fixtures).assertNoFindings();
    file.should().receiveParameterTypeNameAllOf(['Cubit', 'Cubit<List<int>>']).check(fixtures).assertNoFindings();
    file.should().receiveParameterTypeNameNoneOf(['Missing', 'Cubit<List<String>>']).check(fixtures).assertNoFindings();
    for (final select in [
      (FilePredicateBuilder b) => b.receiveParameterTypeNameAnyOf(['Missing', 'Cubit<List<int>>']),
      (FilePredicateBuilder b) => b.receiveParameterTypeNameAllOf(['Cubit', 'Cubit<List<int>>']),
      (FilePredicateBuilder b) => b.receiveParameterTypeNameNoneOf(['Missing', 'Cubit<List<String>>']),
    ]) {
      final report = select(
        Heimdall.files().that().haveName('nullable_generic.dart').and(),
      ).should().receiveParameterTypeName('Cubit').check(fixtures);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }
  });
}
