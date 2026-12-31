import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  late HeimdallProject project;

  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/call_classification');
    expect(project.parseErrors, isEmpty);
  });

  for (final (method, type, name, isConstructor) in [
    ('number', 'int', 'parse', false),
    ('date', 'DateTime', 'parse', false),
    ('now', 'DateTime', 'now', true),
    ('waitForAll', 'Future', 'wait', false),
    ('value', 'Future', 'value', true),
  ]) {
    test('classifies SDK invocation $type.$name consistently', () {
      final member = Heimdall.methods().that().haveName(method);
      final file = Heimdall.files().that().resideInPath('calls.dart').should();
      expect(member.should().callConstructor(type).check(project).findings.isEmpty, isConstructor);
      expect(member.should().callMethod(name).check(project).findings.isEmpty, !isConstructor);
      expect(member.should().callStaticMethod(type, name).check(project).findings.isEmpty, !isConstructor);
      expect(file.callStaticMethod(type, name).check(project).findings.isEmpty, !isConstructor);
    });
  }

  test('an SDK static method stored in a local is not a constructor', () {
    Heimdall.methods().that().haveName('storedParse').should().notCallConstructor('int').check(project).assertNoFindings();
  });

  test('argument filters distinguish SDK methods from named constructors in both scopes', () {
    final number = Heimdall.methods().that().haveName('number');
    final now = Heimdall.methods().that().haveName('now');
    final file = Heimdall.files().that().resideInPath('calls.dart');
    number.should().callMethodWithArguments('parse', receiver: 'int', positionalArguments: ["'42'"]).check(project).assertNoFindings();
    number.should().notCallConstructorWithArguments('int', constructorName: 'parse').check(project).assertNoFindings();
    now.should().callConstructorWithArguments('DateTime', constructorName: 'now').check(project).assertNoFindings();
    now.should().notCallMethodWithArguments('now', receiver: 'DateTime').check(project).assertNoFindings();
    file.should().notCallConstructorWithArguments('int', constructorName: 'parse').check(project).assertNoFindings();
    file.should().notCallMethodWithArguments('now', receiver: 'DateTime').check(project).assertNoFindings();
  });

  for (final (method, type) in [('createBox', 'Box'), ('createNamedBox', 'Box'), ('createPrefixedBox', 'Box'), ('createFuture', 'Future')]) {
    test('$method resolves a stored generic constructor without its type arguments', () {
      final member = Heimdall.methods().that().haveName(method);
      member.should().callConstructor(type).check(project).assertNoFindings();
      member.should().notCallMethod('create').check(project).assertNoFindings();
    });
  }

  test('a stored generic constructor must actually be invoked', () {
    Heimdall.methods().that().haveName('unused').should().notCallConstructor('Box').check(project).assertNoFindings();
  });

  for (final (method, name) in [('direct', 'Box'), ('prefixed', 'Box'), ('stored', 'build')]) {
    test('argument filters exclude the constructor invoked in $method', () {
      final selected = Heimdall.methods().that().haveName(method);
      selected.should().callConstructor('Box').check(project).assertNoFindings();
      selected.should().notCallMethodWithArguments(name, positionalArguments: []).check(project).assertNoFindings();
    });
  }

  test('file argument filters distinguish constructors from methods with the same name', () {
    final file = Heimdall.files().that().resideInPath('constructors.dart');
    file.should().notCallMethodWithArguments('Box', receiver: '').check(project).assertNoFindings();
    file.should().notCallMethodWithArguments('Box', receiver: 'models').check(project).assertNoFindings();
    file.should().notCallMethodWithArguments('build').check(project).assertNoFindings();
    file.should().callMethodWithArguments('Box', receiver: 'receiver').check(project).assertNoFindings();
  });

  test('mismatched constructor arguments skip package resolution in both scopes', () {
    const uri = 'package:pub_semver/pub_semver.dart';
    final snapshot = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packages: ['pub_semver']),
    ).importPath('test/code_fixtures/call_classification');
    final member = Heimdall.methods().that().haveName('viaPackage').should();
    final file = Heimdall.files().that().resideInPath('constructors.dart').should();

    member.notCallConstructorWithArguments('Version', constructorName: 'parse', exactArguments: true).check(snapshot).assertNoFindings();
    file.notCallConstructorWithArguments('Version', constructorName: 'parse', positionalArguments: ["'2.0.0'"]).check(snapshot).assertNoFindings();
    member
        .notCallConstructorWithArguments('Version', constructorName: 'parse', namedArguments: {'value': "'1.2.3'"})
        .check(snapshot)
        .assertNoFindings();
    expect(snapshot.referenceSources.isLoaded(uri), isFalse);

    member.callConstructorWithArguments('Version', constructorName: 'parse', positionalArguments: ["'1.2.3'"]).check(snapshot).assertNoFindings();
    expect(snapshot.referenceSources.isLoaded(uri), isTrue);
  });

  group('permitted packages and aliases', () {
    late HeimdallProject allowed;
    setUpAll(() {
      allowed = HeimdallFileImporter(
        useCache: false,
        referenceOptions: ReferenceImportOptions(packages: ['pub_semver']),
      ).importPath('test/code_fixtures/call_classification');
    });

    for (final (method, type, name) in [
      ('viaSdkAlias', 'LocalClock', 'now'),
      ('viaPackage', 'Version', 'parse'),
      ('viaPackageAlias', 'Release', 'parse'),
    ]) {
      test('$type.$name is a constructor in each call rule', () {
        final selected = Heimdall.methods().that().haveName(method);
        selected.should().callConstructor(type).check(allowed).assertNoFindings();
        selected.should().notCallStaticMethod(type, name).check(allowed).assertNoFindings();
        selected.should().notCallMethodWithArguments(name).check(allowed).assertNoFindings();
        Heimdall.files().that().resideInPath('constructors.dart').should().notCallStaticMethod(type, name).check(allowed).assertNoFindings();
      });
    }

    test('a real static method remains visible and package permissions apply per project', () {
      Heimdall.methods().that().haveName('realStatic').should().callStaticMethod('Version', 'primary').check(allowed).assertNoFindings();
      Heimdall.methods().that().haveName('viaPackage').should().notCallConstructor('Version').check(project).assertNoFindings();
    });
  });

  for (final method in ['invoke', 'invokeThis', 'invokeCall', 'invokeWrapped', 'readWrapped', 'invokeExplicit', 'invokeInherited', 'invokeSuper']) {
    test('$method reads the callback field', () {
      Heimdall.methods().that().haveName(method).should().accessField('callback').check(project).assertNoFindings();
    });
  }

  for (final method in ['invokeShadowed', 'invokeOther', 'cascadeOther']) {
    test('$method does not read the receiver’s callback field', () {
      Heimdall.methods().that().haveName(method).should().notAccessField('callback').check(project).assertNoFindings();
    });
  }
}
