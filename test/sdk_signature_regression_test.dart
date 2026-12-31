import 'dart:async';
import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_filter.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

import 'code_fixtures/sdk_inference/alias.dart' as alias;
import 'code_fixtures/sdk_inference/custom.dart' as custom;
import 'code_fixtures/sdk_inference/lookup.dart' as lookup;
import 'code_fixtures/sdk_inference/sdk.dart' as sdk;

typedef _NullableInt = int?;

// Capture the compiler's inferred return type without reading late variables.
Type _returnType<T>(T Function() callback) => T;

void main() {
  const root = 'test/code_fixtures/sdk_inference';
  final project = const HeimdallFileImporter(useCache: false).importPath(root);
  setUpAll(() => expect(project.parseErrors, isEmpty));

  test('production sources contain no hardcoded SDK type strings', () {
    const allowed = {'dynamic', 'void', 'null', 'Null', 'Object', 'bool', 'num', 'int', 'double', 'String'};
    final sdkTypes = <String>{
      'Never',
      for (final uri in project.referenceOptions.sdkLibraries) ...project.referenceLibraries.library(uri)!.types,
    }..removeAll(allowed);
    expect(sdkTypes, containsAll(['List', 'Map', 'Set', 'Queue', 'Future']));

    bool usesSdkType(TypeUse type) {
      final record = type.recordShape;
      final signature = type.function;
      if (record != null) {
        return record.positional.any(usesSdkType) || record.named.values.any(usesSdkType);
      }
      if (signature != null) {
        return usesSdkType(signature.returnType) ||
            signature.inputs.any((input) => usesSdkType(input.type)) ||
            signature.binders.any((binder) => binder.bound != null && usesSdkType(binder.bound!));
      }
      return sdkTypes.contains(type.name.split('.').last) || type.arguments.any(usesSdkType);
    }

    final scope = project.typeDeclarations.first.node;
    bool fixed(String text) {
      final type = TypeFilter(text, scope, null).read();
      return type != null && usesSdkType(type);
    }

    for (final text in ['Queue', 'Never?', 'core.Map<String, _>', 'Box<Set<int>>', 'Future<_> Function()']) {
      expect(fixed(text), isTrue, reason: text);
    }
    for (final text in [...allowed, 'int Function(String)', 'Expected a List of files', '_']) {
      expect(fixed(text), isFalse, reason: text);
    }

    final rules = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath();
    expect(rules.parseErrors, isEmpty);
    final literals = [
      for (final file in rules.files)
        for (final literal in file.expressions.whereType<StringLiteral>())
          (
            path: file.relativePath,
            offset: literal.offset,
            value: literal is StringInterpolation
                ? literal.elements.map((part) => part is InterpolationString ? part.value : '_').join()
                : literal.stringValue,
          ),
    ];
    expect(literals.where((entry) => entry.path.startsWith('src/library/signatures/')).map((entry) => entry.value), contains('dynamic'));
    expect(literals.where((entry) => entry.value != null && fixed(entry.value!)), isEmpty);
  });

  void checkSignatures(
    String file, {
    required Map<String, (Type, Type)> exposed,
    required Map<String, (Type, Type)> concrete,
    List<String> otherDeclarations = const [],
  }) {
    final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: file).check(project);
    final messages = report.findings.map((finding) => finding.message).toList();
    final cases = {...exposed, ...concrete};

    test('$file covers every declaration and checks the fixture types with Dart', () {
      expect(cases, hasLength(exposed.length + concrete.length));
      final selected = project.declarations.where((item) => item.relativePath == file && item.isPublic);
      expect(selected.map((item) => item.name), unorderedEquals([...cases.keys, ...otherDeclarations]));
      expect(report.checkedCount, selected.length);
      for (final entry in cases.entries) {
        final (actual, expected) = entry.value;
        expect(actual, expected, reason: entry.key);
      }
      expect(messages, everyElement(isIn(cases.keys.map((name) => '$name has public dynamic type'))));
    });

    for (final name in cases.keys) {
      final leak = exposed.containsKey(name);
      test('$file $name ${leak ? 'exposes dynamic' : 'has a concrete result'}', () {
        final matches = messages.where((message) => message == '$name has public dynamic type');
        expect(matches, hasLength(leak ? 1 : 0), reason: 'Dart return type: ${cases[name]!.$2}');
      });
    }
  }

  checkSignatures(
    'sdk.dart',
    exposed: {
      'listIndex': (_returnType(sdk.listIndex), dynamic),
      'mapIndex': (_returnType(sdk.mapIndex), dynamic),
      'hashIndex': (_returnType(sdk.hashIndex), dynamic),
      'viewIndex': (_returnType(sdk.viewIndex), dynamic),
      'aliasIndex': (_returnType(sdk.aliasIndex), dynamic),
      'setLookup': (_returnType(sdk.setLookup), dynamic),
      'hashLookup': (_returnType(sdk.hashLookup), dynamic),
      'queueFirst': (_returnType(sdk.queueFirst), dynamic),
      'listFirst': (_returnType(sdk.listFirst), dynamic),
      'literalList': (_returnType(sdk.literalList), dynamic),
      'literalSet': (_returnType(sdk.literalSet), dynamic),
      'literalMap': (_returnType(sdk.literalMap), dynamic),
      'literalSpread': (_returnType(sdk.literalSpread), Map<int, dynamic>),
      'literalIf': (_returnType(sdk.literalIf), Map<String, dynamic>),
      'literalFor': (_returnType(sdk.literalFor), Map<String, dynamic>),
      'literalPlain': (_returnType(sdk.literalPlain), Map<String, dynamic>),
      'prefixMap': (_returnType(sdk.prefixMap), Map<String, dynamic>),
      'listRange': (_returnType(sdk.listRange), dynamic),
      'listPlus': (_returnType(sdk.listPlus), List<dynamic>),
      'mapEntries': (_returnType(sdk.mapEntries), dynamic),
      'listIterator': (_returnType(sdk.listIterator), dynamic),
      'streamValue': (_returnType(sdk.streamValue), Stream<dynamic>),
      'streamFromFuture': (_returnType(sdk.streamFromFuture), Stream<dynamic>),
      'streamFromFutures': (_returnType(sdk.streamFromFutures), Stream<dynamic>),
      'streamPeriodic': (_returnType(sdk.streamPeriodic), Stream<dynamic>),
      'streamTake': (_returnType(sdk.streamTake), Stream<dynamic>),
      // Dart 3.14.2 infers Future<dynamic> here. analyzer 14.7.0 reports Future<Object>.
      'futureValue': (_returnType(sdk.futureValue), Future<dynamic>),
      'futureDynamicValue': (_returnType(sdk.futureDynamicValue), Future<dynamic>),
      'futureWait': (_returnType(sdk.futureWait), Future<List<dynamic>>),
      'delayed': (_returnType(sdk.delayed), Future<dynamic>),
      'streamSubscription': (_returnType(sdk.streamSubscription), Future<dynamic>),
      'completerFuture': (_returnType(sdk.completerFuture), Future<dynamic>),
      'queueCtor': (_returnType(sdk.queueCtor), Queue<dynamic>),
      'hashCtor': (_returnType(sdk.hashCtor), HashMap<dynamic, dynamic>),
      'listCtor': (_returnType(sdk.listCtor), List<dynamic>),
      'streamTransform': (_returnType(sdk.streamTransform), Stream<dynamic>),
      'streamMap': (_returnType(sdk.streamMap), Stream<Future<dynamic>>),
      'futureEmpty': (_returnType(sdk.futureEmpty), Future<dynamic>),
      'futureAsync': (_returnType(sdk.futureAsync), Future<dynamic>),
      'futureDelayed': (_returnType(sdk.futureDelayed), Future<dynamic>),
      'futureError': (_returnType(sdk.futureError), Future<dynamic>),
      'iterableGenerate': (_returnType(sdk.iterableGenerate), Iterable<dynamic>),
      'setFrom': (_returnType(sdk.setFrom), Set<dynamic>),
      'mapFrom': (_returnType(sdk.mapFrom), Map<dynamic, dynamic>),
      'mapSet': (_returnType(sdk.mapSet), dynamic),
      'mapCast': (_returnType(sdk.mapCast), dynamic),
      'listCast': (_returnType(sdk.listCast), dynamic),
      'listIndexed': (_returnType(sdk.listIndexed), dynamic),
      'mapEntryValue': (_returnType(sdk.mapEntryValue), dynamic),
      'setUnion': (_returnType(sdk.setUnion), dynamic),
      'mapOf': (_returnType(sdk.mapOf), Map<int, dynamic>),
      'listOf': (_returnType(sdk.listOf), List<dynamic>),
      'iterableOf': (_returnType(sdk.iterableOf), Iterable<dynamic>),
      'streamCtor': (_returnType(sdk.streamCtor), StreamController<dynamic>),
    },
    concrete: {
      'listIndexWhere': (_returnType(sdk.listIndexWhere), int),
      'futureObjectValue': (_returnType(sdk.futureObjectValue), Future<Object>),
      'listOk': (_returnType(sdk.listOk), int),
      'setOk': (_returnType(sdk.setOk), bool),
      'streamOk': (_returnType(sdk.streamOk), Future<bool>),
      'streamDrain': (_returnType(sdk.streamDrain), Future<int>),
      'streamDrainExplicit': (_returnType(sdk.streamDrainExplicit), Future<int>),
      'listIndexedKey': (_returnType(sdk.listIndexedKey), int),
      'listTyped': (_returnType(sdk.listTyped), String),
      'setTyped': (_returnType(sdk.setTyped), int),
      'mapTyped': (_returnType(sdk.mapTyped), int),
      'setConverted': (_returnType(sdk.setConverted), int),
      'mapConverted': (_returnType(sdk.mapConverted), Map<int, int>),
      'mapKeys': (_returnType(sdk.mapKeys), int),
      'typedIterator': (_returnType(sdk.typedIterator), bool),
    },
  );

  checkSignatures(
    'custom.dart',
    exposed: {
      'unknownGetter': (_returnType(custom.unknownGetter), dynamic),
      'conditionalValue': (_returnType(custom.conditionalValue), Map<int, dynamic>),
      'parcelPayload': (_returnType(custom.parcelPayload), dynamic),
      'spreadDynamic': (_returnType(custom.spreadDynamic), List<dynamic>),
      'loopDynamic': (_returnType(custom.loopDynamic), List<dynamic>),
      'rightIndex': (_returnType(custom.rightIndex), dynamic),
      'rightPayload': (_returnType(custom.rightPayload), dynamic),
      'reversedIndex': (_returnType(custom.reversedIndex), dynamic),
      'reversedPayload': (_returnType(custom.reversedPayload), dynamic),
      'localFirst': (_returnType(custom.localFirst), dynamic),
      'localChain': (_returnType(custom.localChain), dynamic),
      'spreadRawKeys': (_returnType(custom.spreadRawKeys), dynamic),
    },
    concrete: {
      'objectMethod': (_returnType(custom.objectMethod), String),
      'objectGetter': (_returnType(custom.objectGetter), int),
      'conditionalKey': (_returnType(custom.conditionalKey), Map<int, int>),
      'parcelIndex': (_returnType(custom.parcelIndex), int),
      'spreadConcrete': (_returnType(custom.spreadConcrete), List<int>),
      'loopConcrete': (_returnType(custom.loopConcrete), List<int>),
      'leftIndex': (_returnType(custom.leftIndex), int),
      'leftPayload': (_returnType(custom.leftPayload), int),
      'concreteIndex': (_returnType(custom.concreteIndex), int),
      'concretePayload': (_returnType(custom.concretePayload), int),
      'localFirstInt': (_returnType(custom.localFirstInt), int),
      'localCount': (_returnType(custom.localCount), int),
      'localTypedChain': (_returnType(custom.localTypedChain), int),
    },
  );

  checkSignatures(
    'alias.dart',
    otherDeclarations: const ['Map'],
    exposed: {
      'aliasReturnsDynamic': (_returnType(alias.aliasReturnsDynamic), dynamic),
    },
    concrete: {
      'aliasReturnsInt': (_returnType(alias.aliasReturnsInt), int),
    },
  );

  checkSignatures(
    'lookup.dart',
    exposed: {
      'rawIndex': (_returnType(lookup.rawIndex), dynamic),
      'treeIndex': (_returnType(lookup.treeIndex), dynamic),
      'customIndex': (_returnType(lookup.customIndex), dynamic),
    },
    concrete: {
      'concreteIndex': (_returnType(lookup.concreteIndex), _NullableInt),
      'setLookup': (_returnType(lookup.setLookup), _NullableInt),
      'queueFirst': (_returnType(lookup.queueFirst), int),
      'concreteCustomIndex': (_returnType(lookup.concreteCustomIndex), int),
      'boundedIndex': (_returnType(lookup.boundedIndex), num),
    },
  );

  test('denied SDK lookup keeps unresolved indices unknown and preserves local operators', () {
    final restricted = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(root);
    expect(restricted.parseErrors, isEmpty);
    final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lookup.dart').check(restricted);
    expect(report.checkedCount, 8);
    expect(report.findings.map((finding) => finding.message), ['customIndex has public dynamic type']);
  });

  group('ignoredTypes', () {
    const maps = ['plain', 'conditional', 'repeated', 'spread'];
    const constructors = ['prefixed', 'unprefixed'];
    const all = [...maps, 'set', ...constructors];

    void checkIgnored(String? ignored, List<String> expected) {
      test('ignoring $ignored preserves all other findings', () {
        final report = Heimdall.code()
            .publicSignaturesShouldNotUseDynamic(
              pathPattern: 'ignored.dart',
              ignoredTypes: {?ignored},
            )
            .check(project);
        expect(report.checkedCount, all.length);
        expect(report.findings.map((finding) => finding.message), unorderedEquals([for (final name in expected) '$name has public dynamic type']));
      });
    }

    checkIgnored(null, all);
    checkIgnored('Set', [...maps, ...constructors]);
    checkIgnored('Map', ['set', 'prefixed']);
    checkIgnored('core.Map', [...maps, 'set', 'unprefixed']);
    checkIgnored('Map<String, dynamic>', ['set', 'prefixed']);
    checkIgnored('core.Map<String, dynamic>', [...maps, 'set', 'unprefixed']);
  });
}
