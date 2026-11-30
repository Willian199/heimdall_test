import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';

/// Fluent condition builder for class and type declaration rules.
///
/// Conditions are evaluated for each declaration selected by the class rule
/// scope and predicate chain.
final class ClassShouldBuilder implements HeimdallShouldBuilder<HeimdallDeclaration, ClassShouldBuilder> {
  /// Creates a class condition builder.
  ClassShouldBuilder({required this.predicate, required this.inverted})
    : _chain = ConditionChain<HeimdallDeclaration>(),
      _descriptionPrefix = null,
      _failOnEmptySelection = true,
      _selector = ((project) => project.typeDeclarations);

  /// Creates a class condition builder that continues an existing [rule].
  ClassShouldBuilder.fromRule(
    HeimdallRule<HeimdallDeclaration> rule, {
    required bool useOr,
  }) : predicate = rule.predicate,
       inverted = rule.inverted,
       _chain = ConditionChain(condition: rule.condition, useOr: useOr),
       _selector = rule.selector,
       _descriptionPrefix = rule.descriptionPrefix ?? rule.description,
       _failOnEmptySelection = rule.failOnEmptySelection;

  /// Predicate that selects checked declarations.
  final HeimdallPredicate<HeimdallDeclaration> predicate;

  /// Whether generated rules should invert their final condition.
  final bool inverted;
  final ConditionChain<HeimdallDeclaration> _chain;
  final String? _descriptionPrefix;
  final Selector<HeimdallDeclaration> _selector;
  bool _failOnEmptySelection;

  @override
  ClassShouldBuilder andShould() {
    _chain.next.isOr = false;
    return this;
  }

  @override
  ClassShouldBuilder orShould() {
    _chain.next.isOr = true;
    return this;
  }

  @override
  ClassShouldBuilder not() {
    _chain.next.negate();
    return this;
  }

  /// Allows the generated rule to select no classes.
  ClassShouldBuilder allowEmpty() => failOnEmpty(false);

  /// Configures whether the generated rule should fail on an empty selection.
  ClassShouldBuilder failOnEmpty(bool value) {
    _failOnEmptySelection = value;
    return this;
  }

  @override
  HeimdallRule<HeimdallDeclaration> satisfy(
    HeimdallCondition<HeimdallDeclaration> condition,
  ) {
    _chain.add(condition);
    return _build();
  }

  /// Requires matching classes to be public.
  HeimdallRule<HeimdallDeclaration> bePublic() => satisfy(
    _classFlagCondition('be public', (item) => item.isPublic),
  );

  /// Requires matching classes to be private.
  HeimdallRule<HeimdallDeclaration> bePrivate() => satisfy(
    _classFlagCondition('be private', (item) => item.isPrivate),
  );

  /// Requires matching classes to be final.
  HeimdallRule<HeimdallDeclaration> beFinal() => satisfy(
    _classFlagCondition('be final', (item) => item.isFinal),
  );

  /// Requires matching classes to be abstract.
  HeimdallRule<HeimdallDeclaration> beAbstract() => satisfy(
    _classFlagCondition('be abstract', (item) => item.isAbstract),
  );

  /// Requires matching declarations to be enums.
  HeimdallRule<HeimdallDeclaration> beEnums() => satisfy(
    _classFlagCondition('be enum', (item) => item.isEnum),
  );

  /// Requires matching declarations to be mixins.
  HeimdallRule<HeimdallDeclaration> beMixins() => satisfy(
    _classFlagCondition('be mixin', (item) => item.isMixin),
  );

  /// Requires matching classes to be sealed.
  HeimdallRule<HeimdallDeclaration> beSealed() => satisfy(
    _classFlagCondition('be sealed', (item) => item.isSealed),
  );

  /// Requires matching classes to be base.
  HeimdallRule<HeimdallDeclaration> beBase() => satisfy(
    _classFlagCondition('be base', (item) => item.isBase),
  );

  /// Requires matching declarations to be interfaces.
  HeimdallRule<HeimdallDeclaration> beInterfaces() => satisfy(
    _classFlagCondition('be interface', (item) => item.isInterface),
  );

  /// Requires matching declarations to be extension types.
  HeimdallRule<HeimdallDeclaration> beExtensionTypes() => satisfy(
    _classFlagCondition('be extension type', (item) => item.isExtensionType),
  );

  HeimdallRule<HeimdallDeclaration> _build() {
    final condition = _chain.condition;
    final prefix = _descriptionPrefix ?? _classRulePrefix(inverted: inverted, predicateDescription: predicate.description);

    return HeimdallRule(
      descriptionPrefix: prefix,
      selector: _selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: _failOnEmptySelection,
    );
  }

  /// Creates a class condition from a boolean [test].
  ///
  /// The produced [HeimdallFindings] always carries its subject with full
  /// location (file, line, column) so that [HeimdallCondition.not] can
  /// invert the result and still report a located finding.
  static HeimdallCondition<HeimdallDeclaration> _classFlagCondition(
    String description,
    bool Function(HeimdallDeclaration item) test,
  ) {
    return HeimdallCondition(description, (item, project) {
      final List<HeimdallValidationInfo> findings;

      if (test(item)) {
        findings = const <HeimdallValidationInfo>[];
      } else {
        final location = item.location;

        findings = [
          HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: location.lineNumber,
            column: location.columnNumber,
            message: '${item.name} should $description',
          ),
        ];
      }

      return HeimdallFindings(
        subject: item,
        passed: findings.isEmpty,
        findings: findings,
      );
    });
  }
}

String _classRulePrefix({
  required bool inverted,
  required String predicateDescription,
}) {
  final subject = inverted ? 'no classes' : 'classes';
  if (predicateDescription == ClassPredicateBuilder.alwaysClass.description) {
    return subject;
  }
  return '$subject that $predicateDescription';
}
