import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';

/// Applies [classPredicate] to a member's owner and reports member-level failures.
HeimdallCondition<HeimdallMember> memberShouldBeDeclaredInClassesThat(
  HeimdallPredicate<HeimdallDeclaration> classPredicate,
) {
  return memberCondition(
    'be declared in classes that ${classPredicate.description}',
    (item, project) => classPredicate.test(project.declarationOf(item.owner), project),
  );
}
