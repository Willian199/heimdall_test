import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/name_query.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/analysis/field_access_query.dart';

/// Predicate-side DSL for executable field access rules.
extension MemberAccessFieldPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that access [fieldName].
  MemberPredicateBuilder accessField(String fieldName) {
    return satisfy(_fieldQuery([fieldName]).matches);
  }

  /// Selects members that do not satisfy `accessField`.
  MemberPredicateBuilder notAccessField(String fieldName) {
    return satisfy(_fieldQuery([fieldName]).doesNotMatch);
  }

  /// Selects executable members that access every field in [fieldNames].
  MemberPredicateBuilder accessAllFields(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).predicate(
        (checks) => HeimdallPredicate.allOf(checks, description: 'access all fields ${fieldList.join(', ')}'),
      ),
    );
  }

  /// Selects executable members that access at least one field in [fieldNames].
  MemberPredicateBuilder accessAnyField(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).predicate(
        (checks) => HeimdallPredicate.anyOf(checks, description: 'access any field ${fieldList.join(', ')}'),
        firstMatchOnly: true,
      ),
    );
  }

  /// Selects executable members that access none of [fieldNames].
  MemberPredicateBuilder accessNoFields(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).predicate(
        (checks) => HeimdallPredicate.noneOf(checks, description: 'access no fields ${fieldList.join(', ')}'),
        firstMatchOnly: true,
      ),
    );
  }
}

/// Condition-side DSL for executable field access rules.
extension MemberAccessFieldShouldRules on MemberShouldBuilder {
  /// Requires executable members to access [fieldName].
  HeimdallRule<HeimdallMember> accessField(String fieldName) => satisfy(_fieldQuery([fieldName]).requireMatch);

  /// Requires members not to satisfy `accessField`.
  HeimdallRule<HeimdallMember> notAccessField(String fieldName) {
    return satisfy(memberPredicateCondition(_fieldQuery([fieldName]).matches, prohibited: true));
  }

  /// Requires executable members to access every field in [fieldNames].
  HeimdallRule<HeimdallMember> accessAllFields(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).condition(
        'access all fields ${fieldList.join(', ')}',
        (checks, description) => HeimdallCondition.allOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to access at least one field in [fieldNames].
  HeimdallRule<HeimdallMember> accessAnyField(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).anyCondition(
        'access any field ${fieldList.join(', ')}',
        (checks, description) => HeimdallCondition.anyOf(checks, description: description),
      ),
    );
  }

  /// Requires executable members to access none of [fieldNames].
  HeimdallRule<HeimdallMember> accessNoFields(Iterable<String> fieldNames) {
    final fieldList = fieldNames.toNonEmptyList('fieldNames');
    return satisfy(
      _fieldQuery(fieldList).condition(
        'access no fields ${fieldList.join(', ')}',
        (checks, description) => HeimdallCondition.noneOf(checks, description: description),
        prohibited: true,
      ),
    );
  }
}

NameQuery<HeimdallMember> _fieldQuery(List<String> names) => NameQuery(
  names,
  label: (name) => 'access field $name',
  scan: FieldAccessQuery.matches,
  missing: (member, name) => HeimdallValidationInfo(
    filePath: member.sourcePath,
    line: member.line,
    message: '${member.ownerName}.${member.name} does not access field $name',
  ),
);
