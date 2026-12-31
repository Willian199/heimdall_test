import 'dart:async' show FutureOr;

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Language constructs bind to declarations in the selected source SDK.
/// Native type tokens supply the spelling used for the initial lookup only.
@internal
final class LanguageTypes {
  factory LanguageTypes(HeimdallProject project) => LanguageTypes._(
    project.referenceSources.library('dart:core'),
    project.referenceSources.library('dart:async'),
  );

  LanguageTypes._(ReferenceLibrary? core, ReferenceLibrary? asynchronous)
    : bottomName = core == null ? null : Never.toString(),
      list = _site(core, List),
      set = _site(core, Set),
      map = _site(core, Map),
      iterable = _site(core, Iterable),
      stream = _site(asynchronous, Stream),
      future = _site(asynchronous, Future),
      // An uninstantiated union is normalized to dynamic by the VM.
      union = _site(asynchronous, FutureOr<int>),
      stackTrace = _site(core, StackTrace),
      enumBase = _site(core, Enum),
      record = _site(core, Record),
      function = _site(core, Function);

  final SdkClass? list;
  final SdkClass? set;
  final SdkClass? map;
  final SdkClass? iterable;
  final SdkClass? stream;
  final SdkClass? future;
  final SdkClass? union;
  final SdkClass? stackTrace;
  final SdkClass? enumBase;
  final SdkClass? record;
  final SdkClass? function;

  final String? bottomName;

  static TypeUse? bottom(HeimdallProject project, CompilationUnitMember source) {
    final core = project.referenceSources.library('dart:core');
    final name = project.languageTypes.bottomName;
    return core == null || name == null ? null : TypeUse(name: name, source: source, library: core);
  }

  SdkClass? generator({required bool asynchronous}) => asynchronous ? stream : iterable;

  static SdkClass? _site(ReferenceLibrary? library, Type native) {
    if (library == null) {
      return null;
    }
    final model = library.classModelNamed(native.toString().split('<').first);
    return model == null ? null : SdkClass._(library, model);
  }
}

/// A canonical declaration with its permitted source namespace.
@internal
final class SdkClass {
  SdkClass._(this._library, this._model);

  final ReferenceLibrary _library;
  final HeimdallDeclaration _model;

  bool matches(ReferenceTypeDeclaration? reference) => reference?.library == _library && identical(reference?.declaration, _model.node);

  String get name => _model.name;

  TypeUse instantiate([List<TypeUse> arguments = const []]) =>
      TypeUse(name: _model.name, arguments: arguments, source: _model.node, library: _library);
}
