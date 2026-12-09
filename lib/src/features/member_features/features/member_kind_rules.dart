import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';

/// Predicate-side DSL for member kind rules.
extension MemberKindPredicateRules on MemberPredicateBuilder {
  /// Selects members with [kind].
  MemberPredicateBuilder areOfKind(MemberKind kind) => satisfy(_memberIsKind(kind));

  /// Selects members that do not satisfy `areOfKind`.
  MemberPredicateBuilder areNotOfKind(MemberKind kind) {
    return satisfy(
      HeimdallPredicate(
        'not be ${kind.name}',
        (item, project) => !_matchesKind(item, kind),
      ),
    );
  }

  /// Selects members with every kind in [kinds].
  MemberPredicateBuilder areOfAllKinds(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(HeimdallPredicate.allOf(kindList.map(_memberIsKind), description: 'are all kinds ${kindList.join(', ')}'));
  }

  /// Selects members with at least one kind in [kinds].
  MemberPredicateBuilder areOfAnyKind(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(
      HeimdallPredicate.anyOf(kindList.map(_memberIsKind), description: 'are of kind ${kindList.map((kind) => kind.name).join(' or ')}'),
    );
  }

  /// Selects members with none of [kinds].
  MemberPredicateBuilder areOfNoKinds(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(HeimdallPredicate.noneOf(kindList.map(_memberIsKind), description: 'are no kinds ${kindList.join(', ')}'));
  }
}

/// Condition-side DSL for member kind rules.
extension MemberKindShouldRules on MemberShouldBuilder {
  /// Requires members to have [kind].
  HeimdallRule<HeimdallMember> beOfKind(MemberKind kind) => satisfy(_memberShouldBeKind(kind));

  /// Requires members not to satisfy `beOfKind`.
  HeimdallRule<HeimdallMember> notBeOfKind(MemberKind kind) {
    return satisfy(
      prohibitedMemberCondition(
        'be ${kind.name}',
        (item, _) => _matchesKind(item, kind),
      ),
    );
  }

  /// Requires members to have every kind in [kinds].
  HeimdallRule<HeimdallMember> beOfAllKinds(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(HeimdallCondition.allOf(kindList.map(_memberShouldBeKind), description: 'be all kinds ${kindList.join(', ')}'));
  }

  /// Requires members to have at least one kind in [kinds].
  HeimdallRule<HeimdallMember> beOfAnyKind(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(
      HeimdallCondition.anyOf(kindList.map(_memberShouldBeKind), description: 'be of kind ${kindList.map((kind) => kind.name).join(' or ')}'),
    );
  }

  /// Requires members to have none of [kinds].
  HeimdallRule<HeimdallMember> beOfNoKinds(Iterable<MemberKind> kinds) {
    final kindList = kinds.toNonEmptyList('kinds');
    return satisfy(HeimdallCondition.noneOf(kindList.map(_memberShouldBeKind), description: 'be no kinds ${kindList.join(', ')}'));
  }
}

HeimdallPredicate<HeimdallMember> _memberIsKind(MemberKind kind) {
  return HeimdallPredicate('are ${kind.name}', (item, _) => _matchesKind(item, kind));
}

HeimdallCondition<HeimdallMember> _memberShouldBeKind(MemberKind kind) {
  return memberCondition('be of kind ${kind.name}', (item, _) => _matchesKind(item, kind));
}

bool _matchesKind(HeimdallMember item, MemberKind kind) {
  return switch (kind) {
    MemberKind.method => item.isMethod,
    MemberKind.constructor => item.isConstructor,
    MemberKind.factoryConstructor => item.isConstructor && item.isFactory,
    MemberKind.generativeConstructor => item.isConstructor && !item.isFactory,
  };
}
