import 'package:heimdall_test/heimdall_test.dart';

/// Requires [test] to pass and reports failures at the declaration's source line.
HeimdallCondition<HeimdallDeclaration> declarationCondition(
  String description,
  bool Function(HeimdallDeclaration item) test,
) {
  return HeimdallCondition(description, (item, project) {
    final passed = test(item);
    return HeimdallFindings(
      subject: item,
      passed: passed,
      findings: [
        if (!passed)
          HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: item.line,
            message: '${item.name} should $description',
          ),
      ],
    );
  });
}
