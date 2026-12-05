import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/rule_chain.dart';

/// Fluent predicate builder for class-member rules.
///
/// Each predicate narrows the members that the later condition chain will
/// validate. The default selection is every member in the configured member
/// scope.
final class MemberPredicateBuilder implements HeimdallPredicateBuilder<HeimdallMember, MemberPredicateBuilder, MemberShouldBuilder> {
  /// Creates a member predicate builder.
  MemberPredicateBuilder({required this.inverted, required this.selection});

  /// Whether generated rules should invert their final condition.
  final bool inverted;

  /// Member group selected by this builder.
  final MemberSelection selection;
  final _chain = PredicateChain<HeimdallMember>(alwaysMember);

  @override
  MemberPredicateBuilder and() {
    _chain.next.isOr = false;
    return this;
  }

  @override
  MemberPredicateBuilder or() {
    _chain.next.isOr = true;
    return this;
  }

  @override
  MemberPredicateBuilder not() {
    _chain.next.negate();
    return this;
  }

  @override
  MemberPredicateBuilder satisfy(HeimdallPredicate<HeimdallMember> predicate) {
    _chain.add(predicate);
    return this;
  }

  /// Selects public members.
  MemberPredicateBuilder arePublic() => satisfy(
    HeimdallPredicate('are public', (item, _) => item.isPublic),
  );

  /// Selects private members.
  MemberPredicateBuilder arePrivate() => satisfy(
    HeimdallPredicate('are private', (item, _) => item.isPrivate),
  );

  /// Selects final fields.
  MemberPredicateBuilder areFinal() => satisfy(
    HeimdallPredicate('are final', (item, _) => item.isFinal),
  );

  /// Selects not final fields.
  MemberPredicateBuilder areNotFinal() => satisfy(HeimdallPredicate('are not final', (item, _) => item.isField && !item.isFinal));

  /// Selects const fields.
  MemberPredicateBuilder areConst() => satisfy(HeimdallPredicate('are const', (item, _) => item.isField && item.isConst));

  /// Selects not const fields.
  MemberPredicateBuilder areNotConst() => satisfy(HeimdallPredicate('are not const', (item, _) => item.isField && !item.isConst));

  /// Selects mutable fields.
  MemberPredicateBuilder areMutable() => satisfy(HeimdallPredicate('are mutable', (item, _) => item.isField && !item.isFinal && !item.isConst));

  /// Selects not mutable fields.
  MemberPredicateBuilder areNotMutable() =>
      satisfy(HeimdallPredicate('are not mutable', (item, _) => item.isField && (item.isFinal || item.isConst)));

  /// Selects nullable fields.
  /// Uses the written or inferred static field type; unknown types do not match.
  MemberPredicateBuilder areNullable() => satisfy(
    HeimdallPredicate(
      'are nullable',
      (item, project) => project.staticTypes.fieldIsNullable(item) == true,
    ),
  );

  /// Selects not nullable fields.
  /// Uses the written or inferred static field type; unknown types do not match.
  MemberPredicateBuilder areNotNullable() => satisfy(
    HeimdallPredicate(
      'are not nullable',
      (item, project) => project.staticTypes.fieldIsNullable(item) == false,
    ),
  );

  /// Selects static fields and methods.
  MemberPredicateBuilder areStatic() => satisfy(
    HeimdallPredicate('are static', (item, _) => item.isStatic),
  );

  @override
  MemberShouldBuilder should() {
    return MemberShouldBuilder(
      predicate: _chain.predicate,
      inverted: inverted,
      selection: selection,
    );
  }

  /// Predicate that accepts every member.
  static const alwaysMember = HeimdallPredicate<HeimdallMember>(
    'all members',
    _alwaysMemberPredicate,
  );

  static bool _alwaysMemberPredicate(HeimdallMember _, HeimdallProject project) => true;
}
