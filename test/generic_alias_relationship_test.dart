import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('extends follows the type arguments of a generic superclass alias', () {
    final project = const HeimdallFileImporter(useCache: false).importPath(
      'test/generic_alias_relationship_fixtures/lib',
    );

    final report = Heimdall.classes()
        .that()
        .haveTypeName('ChildThroughAlias')
        .should()
        .extend('ParentAlias<int>')
        .and()
        .notExtend('GenericParent<int>')
        .and()
        .extend('GenericParent<int>', resolution: TypeResolution.hierarchy)
        .and()
        .notExtend('GenericParent<String>', resolution: TypeResolution.hierarchy)
        .check(project);

    expect(report.checkedCount, 1);
    expect(report.findings, isEmpty);
  });
}
