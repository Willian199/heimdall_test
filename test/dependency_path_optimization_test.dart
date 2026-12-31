import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/mapper_refactoring/lib');
  final source = project.fileByRelativePath('library.dart')!;
  const processor = DependencyProcessor();

  for (final value in [
    'dependency.dart',
    'nested/target.dart',
    './dependency.dart',
    'nested//target.dart',
    'nested/../dependency.dart',
    '../dependency.dart',
    '../../../../../../../../outside.dart',
    'target%20space.dart',
    'target space.dart',
    'dotted..name.dart',
    './odd:name.dart',
    'target%23hash.dart',
    'literal%25percent.dart',
    'star*.dart',
    'angle<value>.dart',
    'package:${source.package.name}/nested/target.dart',
    'package:${source.package.name}/target%20space.dart',
  ]) {
    test('local path resolution preserves file URI behavior for $value', () {
      final actual = processor.resolveLocalUri(source, value);
      final expected = _fileUriPath(source, value);

      expect(actual == null ? null : PathMatcher.normalizePath(actual), expected);
    });
  }
}

String? _fileUriPath(HeimdallSourceFile source, String value) {
  final uri = Uri.parse(value);
  final destination = uri.scheme == 'package'
      ? Uri.directory(source.package.rootPath).resolveUri(Uri(pathSegments: ['lib', ...uri.pathSegments.skip(1)]))
      : source.uri.resolveUri(uri);

  try {
    return PathMatcher.normalizePath(destination.toFilePath());
  }
  // The standard URI API rejects some filenames on Windows.
  // ignore: avoid_catching_errors
  on UnsupportedError {
    return null;
  }
}
