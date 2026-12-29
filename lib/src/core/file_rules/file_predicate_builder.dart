import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';

/// Fluent predicate builder for source-file rules.
///
/// Each predicate narrows the files that the later condition chain will
/// validate. The default selection is every imported file.
final class FilePredicateBuilder {
  /// Creates a file predicate builder.
  FilePredicateBuilder({required this.inverted});

  /// Whether generated rules should invert their final condition.
  final bool inverted;
  final _chain = PredicateChain<HeimdallSourceFile>(alwaysFile);

  /// Combines the next predicate with logical `and`.
  FilePredicateBuilder and() {
    _chain.and();
    return this;
  }

  /// Combines the next predicate with logical `or`.
  FilePredicateBuilder or() {
    _chain.or();
    return this;
  }

  /// Negates only the next predicate added to this chain.
  FilePredicateBuilder not() {
    _chain.negate();
    return this;
  }

  /// Adds a custom predicate to the selection.
  FilePredicateBuilder satisfy(
    HeimdallPredicate<HeimdallSourceFile> predicate,
  ) {
    _chain.add(predicate);
    return this;
  }

  /// Starts the condition chain for the selected files.
  FileShouldBuilder should() {
    return FileShouldBuilder(predicate: _chain.predicate, inverted: inverted);
  }

  /// Reports every matching file unless the selector is inverted by `noFiles()`.
  ///
  /// This is useful for policies such as "legacy path must not contain files".
  /// Call `.allowEmpty()` on the returned rule when absence is expected.
  HeimdallRule<HeimdallSourceFile> shouldNotExist() {
    final filePredicate = _chain.predicate;
    return HeimdallRule(
      descriptionPrefix: _fileRulePrefix(
        inverted: inverted,
        predicateDescription: filePredicate.description,
      ),
      selector: (project) => project.files,
      predicate: filePredicate,
      inverted: inverted,
      condition: HeimdallCondition('not exist', (item, _) {
        final findings = <HeimdallValidationInfo>[
          HeimdallValidationInfo(
            filePath: item.absolutePath,
            line: 1,
            column: 1,
            message: 'should not exist',
          ),
        ];
        return HeimdallFindings(
          subject: item,
          passed: false,
          findings: findings,
        );
      }),
    );
  }

  /// Selects files that contain only whitespace.
  FilePredicateBuilder beEmpty() {
    return satisfy(
      HeimdallPredicate(
        'be empty',
        (item, _) => item.content.trim().isEmpty,
      ),
    );
  }

  /// Selects files that are not empty.
  FilePredicateBuilder notBeEmpty() {
    return satisfy(
      HeimdallPredicate(
        'not be empty',
        (item, _) => item.content.trim().isNotEmpty,
      ),
    );
  }

  /// Predicate that accepts every imported file.
  static const alwaysFile = HeimdallPredicate<HeimdallSourceFile>(
    'all files',
    _alwaysFilePredicate,
  );

  static bool _alwaysFilePredicate(
    HeimdallSourceFile _,
    HeimdallProject project,
  ) => true;
}

String _fileRulePrefix({
  required bool inverted,
  required String predicateDescription,
}) {
  final subject = inverted ? 'no files' : 'files';
  if (predicateDescription == FilePredicateBuilder.alwaysFile.description) {
    return subject;
  }
  return '$subject that $predicateDescription';
}
