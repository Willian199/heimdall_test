import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for static member rules.
extension ClassHaveStaticMembersPredicateRules on ClassPredicateBuilder {
  /// Selects classes where every field and method is static.
  ClassPredicateBuilder haveOnlyStaticMembers() {
    return satisfy(_classHasOnlyStaticMembers());
  }

  /// Selects classes with no fields or methods, or at least one non-static field or method.
  ClassPredicateBuilder notHaveOnlyStaticMembers() {
    return satisfy(_classDoesNotHaveOnlyStaticMembers());
  }

  /// Selects classes where every member in [memberNames] is static.
  ClassPredicateBuilder haveStaticMembersNamedAllOf(Iterable<String> memberNames) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallPredicate.allOf(
        memberList.map(_classHasStaticMember),
        description: 'have all static members ${memberList.join(', ')}',
      ),
    );
  }

  /// Selects classes where at least one member in [memberNames] is static.
  ClassPredicateBuilder haveStaticMemberNamedAnyOf(Iterable<String> memberNames) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        memberList.map(_classHasStaticMember),
        description: 'have any static member ${memberList.join(', ')}',
      ),
    );
  }

  /// Selects classes where none of [memberNames] is static.
  ClassPredicateBuilder haveNoStaticMembersNamed(Iterable<String> memberNames) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        memberList.map(_classHasStaticMember),
        description: 'have no static members ${memberList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for static member rules.
extension ClassHaveStaticMembersShouldRules on ClassShouldBuilder {
  /// Requires matching classes to declare only static fields and methods.
  HeimdallRule<HeimdallDeclaration> haveOnlyStaticMembers() {
    return satisfy(_classShouldHaveOnlyStaticMembers());
  }

  /// Requires matching classes to have at least one non-static field or method.
  HeimdallRule<HeimdallDeclaration> notHaveOnlyStaticMembers() {
    return satisfy(_classShouldNotHaveOnlyStaticMembers());
  }

  /// Requires every member in [memberNames] to be static.
  HeimdallRule<HeimdallDeclaration> haveStaticMembersNamedAllOf(
    Iterable<String> memberNames,
  ) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallCondition.allOf(
        memberList.map(_classShouldHaveStaticMember),
        description: 'have all static members ${memberList.join(', ')}',
      ),
    );
  }

  /// Requires at least one member in [memberNames] to be static.
  HeimdallRule<HeimdallDeclaration> haveStaticMemberNamedAnyOf(
    Iterable<String> memberNames,
  ) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallCondition.anyOf(
        memberList.map(_classShouldHaveStaticMember),
        description: 'have any static member ${memberList.join(', ')}',
      ),
    );
  }

  /// Requires none of [memberNames] to be static.
  HeimdallRule<HeimdallDeclaration> haveNoStaticMembersNamed(
    Iterable<String> memberNames,
  ) {
    final memberList = memberNames.toNonEmptyList('memberNames');
    return satisfy(
      HeimdallCondition.noneOf(
        memberList.map(_classShouldHaveStaticMember),
        description: 'have no static members ${memberList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveOnlyStaticMembers() {
  return HeimdallCondition('have only static members', (item, project) {
    final findings = <HeimdallValidationInfo>[];
    var hasEligibleMember = false;

    for (final member in item.syntaxMembers) {
      if (!_isStaticEligibleMember(member)) {
        continue;
      }

      hasEligibleMember = true;

      if (member.isStatic) {
        continue;
      }

      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: member.line,
          message: '${item.name}.${member.name} is not static',
        ),
      );
    }

    if (!hasEligibleMember) {
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} declares no fields or methods',
        ),
      );
    }

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveOnlyStaticMembers() {
  return HeimdallCondition('not have only static members', (item, project) {
    final passed = !_hasOnlyStaticMembers(item);
    final findings = passed
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} declares only static members',
            ),
          ];

    return HeimdallFindings(
      subject: item,
      passed: passed,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveStaticMember(
  String memberName,
) {
  return HeimdallCondition('have static member $memberName', (item, project) {
    final findings = _hasStaticMember(item, memberName)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} does not declare static member $memberName',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallDeclaration> _classHasOnlyStaticMembers() {
  return HeimdallPredicate(
    'have only static members',
    (item, project) => _hasOnlyStaticMembers(item),
  );
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotHaveOnlyStaticMembers() {
  return HeimdallPredicate(
    'not have only static members',
    (item, project) => !_hasOnlyStaticMembers(item),
  );
}

HeimdallPredicate<HeimdallDeclaration> _classHasStaticMember(
  String memberName,
) {
  return HeimdallPredicate(
    'have static member $memberName',
    (item, project) => _hasStaticMember(item, memberName),
  );
}

bool _hasStaticMember(HeimdallDeclaration item, String memberName) {
  return item.syntaxMembers.where(_isStaticEligibleMember).any(
    (member) {
      if (!member.isStatic) {
        return false;
      }

      if (member.isMethod) {
        return member.name == memberName;
      }

      final field = member as FieldDeclaration;

      return field.fields.variables.any(
        (variable) => variable.name.lexeme == memberName,
      );
    },
  );
}

bool _hasOnlyStaticMembers(HeimdallDeclaration item) {
  var hasEligibleMember = false;

  for (final member in item.syntaxMembers) {
    if (!_isStaticEligibleMember(member)) {
      continue;
    }

    if (!member.isStatic) {
      return false;
    }

    hasEligibleMember = true;
  }

  return hasEligibleMember;
}

bool _isStaticEligibleMember(ClassMember member) => member.isField || member.isMethod;
