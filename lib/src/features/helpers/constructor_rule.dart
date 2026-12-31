import 'package:heimdall_test/heimdall_test.dart';

/// Constructor matching shared by file and class rules.
final class ConstructorRule {
  /// Matches a constructor by its written name, including `new`.
  ConstructorRule.named(String name) : _name = name, _description = 'constructor $name', _modifierOffset = null;

  /// Matches const constructors, optionally restricted to a name.
  ConstructorRule.constant([String? name])
    : _name = name,
      _description = name == null ? 'const constructor' : 'const constructor $name',
      _modifierOffset = _constOffset;

  /// Matches factory constructors, optionally restricted to a name.
  ConstructorRule.factory([String? name])
    : _name = name,
      _description = name == null ? 'factory constructor' : 'factory constructor $name',
      _modifierOffset = _factoryOffset;

  final String? _name;
  final String _description;
  final int? Function(WrittenConstructor)? _modifierOffset;

  static int? _constOffset(WrittenConstructor constructor) => constructor.constOffset;
  static int? _factoryOffset(WrittenConstructor constructor) => constructor.factoryOffset;

  /// Includes the owning class when a file rule restricts the constructor search.
  static String fileScope(String? className) => className == null ? '' : ' in $className';

  String _requirement({required bool prohibited, String? className}) => '${prohibited ? 'not ' : ''}declare $_description${fileScope(className)}';

  bool _matches(WrittenConstructor constructor) =>
      (_name == null || constructor.name == _name) && (_modifierOffset == null || _modifierOffset(constructor) != null);

  /// Selects classes by the same test used for diagnostics.
  HeimdallPredicate<HeimdallDeclaration> classPredicate({bool prohibited = false}) => HeimdallPredicate(
    _requirement(prohibited: prohibited),
    (item, _) => item.writtenConstructors.any(_matches) != prohibited,
  );

  /// Reports missing constructors on the class and forbidden ones at each name.
  HeimdallCondition<HeimdallDeclaration> classCondition({bool prohibited = false}) {
    return HeimdallCondition(_requirement(prohibited: prohibited), (item, _) {
      final matches = item.writtenConstructors.where(_matches);
      final findings = [
        if (prohibited)
          for (final match in matches)
            item.unit.nodeFinding(match.node, '${item.name} declares prohibited $_description', offset: match.nameOffset ?? match.node.offset)
        else if (matches.isEmpty)
          HeimdallValidationInfo(filePath: item.sourcePath, line: item.line, message: '${item.name} does not declare $_description'),
      ];
      return HeimdallFindings(subject: item, passed: findings.isEmpty, findings: findings);
    });
  }

  Iterable<WrittenConstructor> _inFile(HeimdallSourceFile file, String? className) sync* {
    for (final declaration in file.members) {
      if (declaration.isTypeDeclaration && (className == null || declaration.name == className)) {
        for (final constructor in declaration.writtenConstructors) {
          if (_matches(constructor)) {
            yield constructor;
          }
        }
      }
    }
  }

  /// Filters on the owning declaration before inspecting its constructors.
  HeimdallPredicate<HeimdallSourceFile> filePredicate({String? className, bool prohibited = false}) => HeimdallPredicate(
    _requirement(prohibited: prohibited, className: className),
    (file, _) => _inFile(file, className).isNotEmpty != prohibited,
  );

  /// Keeps file diagnostics at the requested name or modifier.
  HeimdallCondition<HeimdallSourceFile> fileCondition({String? className, bool prohibited = false}) {
    final label = _requirement(prohibited: prohibited, className: className);
    final target = '$_description${fileScope(className)}';
    final article = _name == null ? 'a ' : '';
    return HeimdallCondition(label, (file, _) {
      final matches = _inFile(file, className);
      final findings = [
        if (prohibited)
          for (final match in matches)
            file.nodeFinding(match.node, 'declares forbidden $target', offset: _modifierOffset?.call(match) ?? match.nameOffset)
        else if (matches.isEmpty)
          HeimdallValidationInfo(filePath: file.absolutePath, message: 'does not declare $article$target'),
      ];
      return HeimdallFindings(subject: file, passed: findings.isEmpty, findings: findings);
    });
  }
}
