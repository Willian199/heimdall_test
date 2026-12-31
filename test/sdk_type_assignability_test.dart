import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:test/test.dart';

import 'architecture_fixtures/sdk_type_assignability/compile_all.dart' as fixtures;

const _root = 'test/architecture_fixtures/sdk_type_assignability/lib';

abstract final class _RegexPatterns {
  static final iterable = RegExp('^Iterable');
  static final list = RegExp('^List');
}

void main() {
  setUpAll(fixtures.main);

  final project = const HeimdallFileImporter(useCache: false).importPath(_root);

  for (final (field, target) in [
    ('rawStream', 'Stream<dynamic>'),
    ('rawTree', 'Map<dynamic, dynamic>'),
    ('listBase', 'Iterable<num>'),
    ('controller', 'StreamSink<num>'),
    ('vectors', 'List<Float32x4>'),
    ('bytes', 'Iterable<num>'),
    ('text', 'Comparable<String>'),
    ('customList', 'Iterable<num>'),
    ('aliasList', 'Iterable<num>'),
    ('bounded', 'Bounded<num>'),
    ('forwardBound', 'ForwardBound<num, num>'),
    ('recursiveBound', 'RecursiveBound<Comparable<dynamic>>'),
  ]) {
    test('$field follows declared SDK ancestors and generic defaults to $target', () {
      final report = Heimdall.fields().that().haveName(field).should().haveDeclaredFieldTypeAssignableTo(target).check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });
  }

  test('generic defaults and ancestor arguments do not allow incompatible values', () {
    for (final (field, target) in [
      ('rawStream', 'Stream<int>'),
      ('listBase', 'Iterable<String>'),
      ('controller', 'StreamSink<String>'),
      ('vectors', 'List<int>'),
      ('text', 'Comparable<num>'),
      ('customList', 'Iterable<String>'),
    ]) {
      Heimdall.fields().that().haveName(field).should().notHaveDeclaredFieldTypeAssignableTo(target).check(project).assertNoFindings();
    }
  });

  test('SDK ancestor syntax retains its namespace despite local int shadowing', () {
    expect(fixtures.rejectsLocalItems(), isFalse);
    Heimdall.fields()
        .that()
        .haveName('shadowedBytes')
        .should()
        .haveDeclaredFieldTypeAssignableTo('core.List<core.int>')
        .check(project)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('shadowedBytes')
        .should()
        .notHaveDeclaredFieldTypeAssignableTo('core.List<int>')
        .check(project)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('localItems')
        .should()
        .notHaveDeclaredFieldTypeAssignableTo('core.List<core.int>')
        .check(project)
        .assertNoFindings();
  });

  test('SDK ancestors resolve in their own library instead of copying consumer prefixes', () {
    final report = Heimdall.fields().that().haveName('values').should().haveDeclaredFieldTypeAssignableTo('core.Iterable<core.num>').check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('SDK hierarchy is shared by field, parameter and class rules', () {
    Heimdall.methods().that().haveName('consume').should().receiveParameterAssignableTo('Iterable<num>').check(project).assertNoFindings();
    Heimdall.classes().that().haveTypeName('IntegerList').should().beAssignableTo('Iterable<num>').check(project).assertNoFindings();
    Heimdall.classes().that().haveTypeName('IntegerList').should().beAssignableTo('List<int>').check(project).assertNoFindings();
    Heimdall.classes()
        .that()
        .haveTypeName('IntegerList')
        .should()
        .beAssignableToTypeNameMatching(_RegexPatterns.iterable)
        .check(project)
        .assertNoFindings();
    Heimdall.classes()
        .that()
        .haveTypeName('IntegerList')
        .should()
        .notImplementTypeNameMatching(_RegexPatterns.list)
        .and()
        .beAssignableToTypeNameMatching(_RegexPatterns.list)
        .check(project)
        .assertNoFindings();
  });

  test('generic extensions infer SDK ancestor arguments and enforce their bounds', () {
    final source = project.declarations.singleWhere((item) => item.name == 'SdkFields').node;
    final numberItems = project.declarations.singleWhere((item) => item.name == 'NumberItems').node as ExtensionDeclaration;
    final stringItems = project.declarations.singleWhere((item) => item.name == 'StringItems').node as ExtensionDeclaration;
    for (final actual in ['Uint8List', 'ListBase<int>', 'IntegerList']) {
      expect(TypeAssignability.applicabilityFor(numberItems, source, actual, project), isNotNull, reason: actual);
      expect(TypeAssignability.applicabilityFor(stringItems, source, actual, project), isNull, reason: actual);
    }
    final invocation = project.declarations.singleWhere((item) => item.name == 'extensionControl');
    expect(ExtensionReferenceIndex(invocation, project).references(numberItems), isTrue);
  });

  test('native SDK members take precedence through aliases and project subclasses', () {
    final extension = project.declarations.singleWhere((item) => item.name == 'ShadowedLength').node as ExtensionDeclaration;
    for (final name in ['lengthThroughAlias', 'inheritedLength']) {
      final invocation = project.declarations.singleWhere((item) => item.name == name);
      expect(ExtensionReferenceIndex(invocation, project).references(extension), isFalse, reason: name);
    }
  });

  test('compiler-provided Never remains visible within consultation scopes', () {
    final references = project.referenceLibraries;
    expect(project.referenceTypes.isIntrinsicVisibleInLibrary(references.library('dart:core')!, 'Never', 'dart:core'), isTrue);
    expect(project.referenceTypes.isIntrinsicVisibleInLibrary(references.library('dart:async')!, 'Never', 'dart:core'), isTrue);
    final disabled = HeimdallFileImporter(referenceOptions: ReferenceImportOptions(sdkLibraries: ['dart:async']), useCache: false).importPath(_root);
    expect(disabled.referenceTypes.isIntrinsicVisibleInLibrary(disabled.referenceLibraries.library('dart:async')!, 'Never', 'dart:core'), isFalse);
  });

  test('disabled SDK consultation cannot infer SDK hierarchy', () {
    final disabled = const HeimdallFileImporter(referenceOptions: ReferenceImportOptions.none(), useCache: false).importPath(_root);
    Heimdall.fields().that().haveName('listBase').should().notHaveDeclaredFieldTypeAssignableTo('Iterable<num>').check(disabled).assertNoFindings();
  });

  test('each SDK ancestor library must be allowed', () {
    final partial = HeimdallFileImporter(
      referenceOptions: ReferenceImportOptions(sdkLibraries: ['dart:collection']),
      useCache: false,
    ).importPath(_root);
    Heimdall.fields().that().haveName('listBase').should().notHaveDeclaredFieldTypeAssignableTo('Iterable<num>').check(partial).assertNoFindings();
  });

  test('ambiguous type candidates cannot establish identity by spelling', () {
    final source = project.declarations.singleWhere((item) => item.name == 'AmbiguousContext').node;
    expect(TypeAssignability.isAssignableTo(source, 'types.Token<int>', 'types.Token<int>', project), isFalse);
  });

  test('allowed package ancestors share scoped resolution without becoming subjects', () {
    final allowed = HeimdallFileImporter(
      referenceOptions: ReferenceImportOptions(packageLibraries: ['package:collection/src/priority_queue.dart']),
      useCache: false,
    ).importPath(_root);
    final files = allowed.files;
    final declarations = allowed.declarations;
    Heimdall.fields()
        .that()
        .haveName('priorityQueue')
        .should()
        .haveDeclaredFieldTypeAssignableTo('queue.PriorityQueue<num>')
        .check(allowed)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('priorityQueue')
        .should()
        .notHaveDeclaredFieldTypeAssignableTo('queue.PriorityQueue<String>')
        .check(allowed)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('priorityQueue')
        .should()
        .notHaveDeclaredFieldTypeAssignableTo('queue.PriorityQueue<num>')
        .check(project)
        .assertNoFindings();
    expect(allowed.files, same(files));
    expect(allowed.declarations, same(declarations));
    expect(allowed.declarations.any((item) => item.name == 'HeapPriorityQueue'), isFalse);
  });
}
