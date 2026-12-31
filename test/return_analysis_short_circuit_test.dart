import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/returned_constructor_parameter_index.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath('test/code_fixtures/executable_syntax/lib');
  final owner = project.classDeclarations.singleWhere((declaration) => declaration.name == 'Sample');
  final member = owner.members.singleWhere((member) => member.name == 'copyWith');

  test('a return with no forwarded fields ends the intersection query', () {
    Iterable<Expression?> returns() sync* {
      yield null;

      throw StateError('Later returns cannot add fields to an empty intersection.');
    }

    final analysis = ReturnedConstructorParameterIndex(
      returns(),
      owner: owner,
      parameterNames: member.parameterNames,
    );

    expect(analysis.fieldsUpdatedInEveryReturn, isEmpty);
  });

  test('members without parameters do not inspect constructor forwarding', () {
    Iterable<Expression?> returns() sync* {
      throw StateError('There are no parameters to forward.');
    }

    final analysis = ReturnedConstructorParameterIndex(
      returns(),
      owner: owner,
      parameterNames: const {},
    );

    expect(analysis.fieldsUpdatedInEveryReturn, isEmpty);
  });
}
