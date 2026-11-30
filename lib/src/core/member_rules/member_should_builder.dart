import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';

/// Fluent condition builder for class-member rules.
///
/// Conditions are evaluated for each member selected by the member rule scope
/// and predicate chain.
final class MemberShouldBuilder implements HeimdallShouldBuilder<HeimdallMember, MemberShouldBuilder> {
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
  MemberShouldBuilder.fromRule(
    HeimdallRule<HeimdallMember> rule, {
    required bool useOr,
  }) : predicate = rule.predicate,
       inverted = rule.inverted,
       selection = rule.continuationContext is MemberSelection ? rule.continuationContext! : MemberSelection.members,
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

  @override
  MemberShouldBuilder andShould() {
    _chain.next.isOr = false;
    return this;
  }

  @override
  MemberShouldBuilder orShould() {
    _chain.next.isOr = true;
    return this;
  }

  @override
  MemberShouldBuilder not() {
    _chain.next.negate();
    return this;
  }

  /// Allows the generated rule to select no members.
  MemberShouldBuilder allowEmpty() => failOnEmpty(false);

  /// Configures whether the generated rule should fail on an empty selection.
  MemberShouldBuilder failOnEmpty(bool value) {
    _failOnEmptySelection = value;
    return this;
  }

  @override
  HeimdallRule<HeimdallMember> satisfy(HeimdallCondition<HeimdallMember> condition) {
    _chain.add(condition);
    return _build();
  }

  /// Requires members to be public.
  HeimdallRule<HeimdallMember> bePublic() => satisfy(
    _memberFlagCondition('be public', (item) => item.isPublic),
  );

  /// Requires members to be private.
  HeimdallRule<HeimdallMember> bePrivate() => satisfy(
    _memberFlagCondition('be private', (item) => item.isPrivate),
  );

  /// Requires fields to be final.
  HeimdallRule<HeimdallMember> beFinal() => satisfy(
    _memberFlagCondition('be final', (item) => item.isFinal),
  );

  /// Requires not final fields.
  HeimdallRule<HeimdallMember> notBeFinal() => satisfy(_memberFlagCondition('be not final', (item) => item.isField && !item.isFinal));

  /// Requires const fields.
  HeimdallRule<HeimdallMember> beConst() => satisfy(_memberFlagCondition('be const', (item) => item.isField && item.isConst));

  /// Requires not const fields.
  HeimdallRule<HeimdallMember> notBeConst() => satisfy(_memberFlagCondition('be not const', (item) => item.isField && !item.isConst));

  /// Requires mutable fields.
  HeimdallRule<HeimdallMember> beMutable() => satisfy(_memberFlagCondition('be mutable', (item) => item.isField && !item.isFinal && !item.isConst));

  /// Requires not mutable fields.
  HeimdallRule<HeimdallMember> notBeMutable() =>
      satisfy(_memberFlagCondition('be not mutable', (item) => item.isField && (item.isFinal || item.isConst)));

  /// Requires explicitly nullable fields.
  /// Uses written annotations; inferred and dynamic nullability are not resolved.
  HeimdallRule<HeimdallMember> beNullable() => satisfy(
    _memberFlagCondition(
      'be explicitly nullable',
      (item) => item.node is FieldDeclaration && (item.node as FieldDeclaration).fields.type?.question != null,
    ),
  );

  /// Requires not explicitly nullable fields.
  /// Uses written annotations; inferred and dynamic nullability are not resolved.
  HeimdallRule<HeimdallMember> notBeNullable() => satisfy(
    _memberFlagCondition(
      'be not explicitly nullable',
      (item) =>
          item.node is FieldDeclaration &&
          (item.node as FieldDeclaration).fields.type != null &&
          (item.node as FieldDeclaration).fields.type?.question == null,
    ),
  );

  /// Requires members to be static.
  HeimdallRule<HeimdallMember> beStatic() => satisfy(
    _memberFlagCondition('be static', (item) => item.isStatic),
  );

  HeimdallRule<HeimdallMember> _build() {
    final condition = _chain.condition;
    final prefix = _descriptionPrefix ?? _memberRulePrefix(inverted: inverted, selection: selection, predicateDescription: predicate.description);

    return HeimdallRule(
      descriptionPrefix: prefix,
      continuationContext: selection,
      selector: _selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: _failOnEmptySelection,
    );
  }

  Iterable<HeimdallMember> _selector(HeimdallProject project) {
    final selectorOverride = _selectorOverride;
    if (selectorOverride != null) {
      return selectorOverride(project);
    }

    return switch (selection) {
      MemberSelection.members => project.classMembers.map(project.memberOf),
      MemberSelection.fields => project.fields.map(project.memberOf),
      MemberSelection.methods => project.methods.map(project.memberOf),
      MemberSelection.constructors => project.constructors.map(project.memberOf),
      MemberSelection.codeUnits => project.codeUnits.map(project.memberOf),
    };
  }

  /// Creates a member condition from a boolean [test].
  ///
  /// The produced [HeimdallFindings] always carries the checked member with full
  /// location (file, line, column) so that [HeimdallCondition.not] can
  /// invert the result and still report a located finding.
  static HeimdallCondition<HeimdallMember> _memberFlagCondition(
    String description,
    bool Function(HeimdallMember item) test,
  ) {
    return HeimdallCondition(description, (item, _) {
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
            message: '${item.ownerName}.${item.name} should $description',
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
