import 'dart:io';

import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Locates the Dart SDK for the current import.
abstract final class DartSdkPathProcessor {
  /// Finds the source SDK for Dart and Flutter test executables.
  ///
  /// The analyzer assumes the executable is `<sdk>/bin/dart`. Flutter tests run
  /// inside `<flutter>/bin/cache/artifacts/engine/<platform>/flutter_tester`,
  /// whose SDK is instead `<flutter>/bin/cache/dart-sdk`.
  static String resolveDartSdkPath(String executable, {String? sdkPath}) {
    final result = locate(executable, sdkPath: sdkPath);
    return result.path ?? (throw result.error!);
  }

  /// Discover the path during import, deferring any failure to the first SDK query.
  @internal
  static ({String? path, Error? error}) locate(String executable, {String? sdkPath}) {
    if (sdkPath != null) {
      if (!DartSdkPathProcessor._isDartSdk(sdkPath)) {
        return (path: null, error: ArgumentError.value(sdkPath, 'sdkPath', 'Expected a Dart SDK directory containing library metadata'));
      }

      return (path: p.normalize(p.absolute(sdkPath)), error: null);
    }

    var directory = p.dirname(p.absolute(executable));

    while (true) {
      for (final candidate in [directory, p.join(directory, 'dart-sdk')]) {
        if (DartSdkPathProcessor._isDartSdk(candidate)) {
          return (path: p.normalize(candidate), error: null);
        }
      }

      final parent = p.dirname(directory);

      if (parent == directory) {
        break;
      }

      directory = parent;
    }

    return (
      path: null,
      error: StateError('Unable to locate the Dart SDK from $executable. Set ReferenceImportOptions(sdkPath: ...) to its source SDK directory.'),
    );
  }

  static bool _isDartSdk(String directory) {
    final internal = p.join(directory, 'lib', '_internal');
    return File(p.join(internal, 'allowed_experiments.json')).existsSync() &&
        (File(p.join(internal, 'sdk_library_metadata', 'lib', 'libraries.dart')).existsSync() ||
            File(p.join(internal, 'libraries.dart')).existsSync());
  }
}
