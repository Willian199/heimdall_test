import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';
import 'package:meta/meta.dart';

/// Fluent condition builder for class-member rules.
///
/// Conditions are evaluated for each member selected by the member rule scope
/// and predicate chain.
final class MemberShouldBuilder {
  /// Creates a member condition builder.
  MemberShouldBuilder({
    required this.predicate,
    required this.inverted,
    required this.selection,
  }) : _chain = ConditionChain<HeimdallMember>(),
       _descriptionPrefix = null,
       _selectorOverride = null,
       _failOnEmptySelection = true;

  /// Creates a member condition builder that continues an existing [rule].
  @internal
  MemberShouldBuilder.fromRule(
    HeimdallRule<HeimdallMember> rule, {
    required bool useOr,
  }) : predicate = rule.predicate,
       inverted = rule.inverted,
       selection = rule.continuationContext ?? MemberSelection.members,
       _chain = ConditionChain(condition: rule.condition, useOr: useOr),
       _descriptionPrefix = rule.descriptionPrefix ?? rule.description,
       _selectorOverride = rule.selector,
       _failOnEmptySelection = rule.failOnEmptySelection;

  /// Predicate that selects checked members.
  final HeimdallPredicate<HeimdallMember> predicate;

  /// Whether generated rules should invert their final condition.
  final bool inverted;

  /// Member group selected by this builder.
  final MemberSelection selection;
  final ConditionChain<HeimdallMember> _chain;
  final String? _descriptionPrefix;
  final Selector<HeimdallMember>? _selectorOverride;
  bool _failOnEmptySelection;

  /// Combines the next condition with logical `and`.
  MemberShouldBuilder andShould() {
    _chain.and();
    return this;
  }

  /// Combines the next condition with logical `or`.
  MemberShouldBuilder orShould() {
    _chain.or();
    return this;
  }

  /// Negates only the next condition added to this chain.
  MemberShouldBuilder not() {
    _chain.negate();
    return this;
  }

  /// Allows the generated rule to select no members.
  MemberShouldBuilder allowEmpty() => failOnEmpty(false);

  /// Configures whether the generated rule should fail on an empty selection.
  MemberShouldBuilder failOnEmpty(bool value) {
    _failOnEmptySelection = value;
    return this;
  }

  /// Adds a custom condition and builds the executable rule.
  HeimdallRule<HeimdallMember> satisfy(HeimdallCondition<HeimdallMember> condition) {
    _chain.add(condition);
    return _build();
  }

  /// Requires members to be public.
  HeimdallRule<HeimdallMember> bePublic() => satisfy(
    _memberFlagCondition('be public', (item, _) => item.isPublic),
  );

  /// Requires members to be private.
  HeimdallRule<HeimdallMember> bePrivate() => satisfy(
    _memberFlagCondition('be private', (item, _) => item.isPrivate),
  );

  /// Requires fields to be final.
  HeimdallRule<HeimdallMember> beFinal() => satisfy(
    _memberFlagCondition('be final', (item, _) => item.isFinal),
  );

  /// Requires not final fields.
  HeimdallRule<HeimdallMember> notBeFinal() => satisfy(_memberFlagCondition('be not final', (item, _) => item.isField && !item.isFinal));

  /// Requires fields to have the `late` modifier, including `late final` fields.
  HeimdallRule<HeimdallMember> beLate() => satisfy(_memberFlagCondition('be late', (item, _) => item.isLate));

  /// Requires fields without the `late` modifier; executable members fail.
  HeimdallRule<HeimdallMember> notBeLate() => satisfy(_memberFlagCondition('be not late', (item, _) => item.isField && !item.isLate));

  /// Requires const fields.
  HeimdallRule<HeimdallMember> beConst() => satisfy(_memberFlagCondition('be const', (item, _) => item.isField && item.isConst));

  /// Requires not const fields.
  HeimdallRule<HeimdallMember> notBeConst() => satisfy(_memberFlagCondition('be not const', (item, _) => item.isField && !item.isConst));

  /// Requires mutable fields.
  HeimdallRule<HeimdallMember> beMutable() =>
      satisfy(_memberFlagCondition('be mutable', (item, _) => item.isField && !item.isFinal && !item.isConst));

  /// Requires not mutable fields.
  HeimdallRule<HeimdallMember> notBeMutable() =>
      satisfy(_memberFlagCondition('be not mutable', (item, _) => item.isField && (item.isFinal || item.isConst)));

  /// Requires nullable fields.
  /// Uses the written or inferred static field type; unknown types do not match.
  HeimdallRule<HeimdallMember> beNullable() => satisfy(
    _memberFlagCondition(
      'be nullable',
      (item, project) => project.staticTypes.fieldIsNullable(item) == true,
    ),
  );

  /// Requires not nullable fields.
  /// Uses the written or inferred static field type; unknown types do not match.
  HeimdallRule<HeimdallMember> notBeNullable() => satisfy(
    _memberFlagCondition(
      'be not nullable',
      (item, project) => project.staticTypes.fieldIsNullable(item) == false,
    ),
  );

  /// Requires members to be static.
  HeimdallRule<HeimdallMember> beStatic() => satisfy(
    _memberFlagCondition('be static', (item, _) => item.isStatic),
  );

  HeimdallRule<HeimdallMember> _build() {
    final condition = _chain.condition;
    final prefix = _descriptionPrefix ?? _memberRulePrefix(inverted: inverted, selection: selection, predicateDescription: predicate.description);

    return HeimdallRule(
      descriptionPrefix: prefix,
      continuationContext: selection,
      selector: _selectorOverride ?? _selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: _failOnEmptySelection,
    );
  }

  Iterable<HeimdallMember> _selector(HeimdallProject project) {
    return switch (selection) {
      MemberSelection.members => project.members,
      MemberSelection.fields => project.members.where((member) => member.isField),
      MemberSelection.methods => project.members.where((member) => member.isMethod),
      MemberSelection.constructors => project.members.where((member) => member.isConstructor),
      MemberSelection.codeUnits => project.files.expand(_codeUnitsInFile),
    };
  }

  // Match the AST projection's per-file order even for interleaved declarations.
  static Iterable<HeimdallMember> _codeUnitsInFile(HeimdallSourceFile file) sync* {
    final constructors = <HeimdallMember>[];
    for (final declaration in file.members) {
      for (final member in declaration.members) {
        if (member.isMethod) {
          yield member;
        } else if (member.isConstructor) {
          constructors.add(member);
        }
      }
    }
    yield* constructors;
  }

  /// Creates a member condition from a boolean [test].
  ///
  /// The produced [HeimdallFindings] always carries the checked member with full
  /// location (file, line, column) so that [HeimdallCondition.not] can
  /// invert the result and still report a located finding.
  static HeimdallCondition<HeimdallMember> _memberFlagCondition(
    String description,
    bool Function(HeimdallMember item, HeimdallProject project) test,
  ) {
    return HeimdallCondition(description, (item, project) {
      final passed = test(item, project);
      return HeimdallFindings(
        subject: item,
        passed: passed,
        findings: passed ? const [] : [HeimdallValidationInfo.forSubject(item, '${item.ownerName}.${item.name} should $description')],
      );
    });
  }
}

String _memberRulePrefix({
  required bool inverted,
  required MemberSelection selection,
  required String predicateDescription,
}) {
  final subject = inverted ? 'no ${selection.name}' : selection.name;
  if (predicateDescription == MemberPredicateBuilder.alwaysMember.description) {
    return subject;
  }
  return '$subject that $predicateDescription';
}
