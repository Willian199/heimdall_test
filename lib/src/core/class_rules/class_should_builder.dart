import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';
import 'package:meta/meta.dart';

/// Fluent condition builder for class and type declaration rules.
///
/// Conditions are evaluated for each declaration selected by the class rule
/// scope and predicate chain.
final class ClassShouldBuilder {
  /// Creates a class condition builder.
  ClassShouldBuilder({required this.predicate, required this.inverted})
    : _chain = ConditionChain<HeimdallDeclaration>(),
      _descriptionPrefix = null,
      _failOnEmptySelection = true,
      _selector = ((project) => project.typeDeclarations);

  /// Creates a class condition builder that continues an existing [rule].
  @internal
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

  /// Combines the next condition with logical `and`.
  ClassShouldBuilder andShould() {
    _chain.and();
    return this;
  }

  /// Combines the next condition with logical `or`.
  ClassShouldBuilder orShould() {
    _chain.or();
    return this;
  }

  /// Negates only the next condition added to this chain.
  ClassShouldBuilder not() {
    _chain.negate();
    return this;
  }

  /// Allows the generated rule to select no classes.
  ClassShouldBuilder allowEmpty() => failOnEmpty(false);

  /// Configures whether the generated rule should fail on an empty selection.
  ClassShouldBuilder failOnEmpty(bool value) {
    _failOnEmptySelection = value;
    return this;
  }

  /// Adds a custom condition and builds the executable rule.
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
      final passed = test(item);
      return HeimdallFindings(
        subject: item,
        passed: passed,
        findings: passed ? const [] : [HeimdallValidationInfo.forSubject(item, '${item.name} should $description')],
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
