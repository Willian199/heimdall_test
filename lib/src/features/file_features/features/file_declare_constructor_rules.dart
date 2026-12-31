import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for declared constructor rules.
extension FileDeclareConstructorPredicateRules on FilePredicateBuilder {
  /// Selects files that declare a constructor named [name].
  FilePredicateBuilder declareConstructor({
    String name = 'new',
    String? className,
  }) {
    return satisfy(ConstructorRule.named(name).filePredicate(className: className));
  }

  /// Selects files that do not declare a constructor named [name].
  FilePredicateBuilder notDeclareConstructor({
    String name = 'new',
    String? className,
  }) {
    return satisfy(ConstructorRule.named(name).filePredicate(className: className, prohibited: true));
  }

  /// Selects files that declare every constructor in [names].
  FilePredicateBuilder declareAllConstructors(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((name) => ConstructorRule.named(name).filePredicate(className: className)),
        description: 'declare all constructors ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }

  /// Selects files that declare at least one constructor in [names].
  FilePredicateBuilder declareAnyConstructor(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((name) => ConstructorRule.named(name).filePredicate(className: className)),
        description: 'declare any constructor ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }

  /// Selects files that declare none of the constructors in [names].
  FilePredicateBuilder declareNoConstructors(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((name) => ConstructorRule.named(name).filePredicate(className: className)),
        description: 'declare no constructors ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }
}

/// Condition-side DSL for declared constructor rules.
extension FileDeclareConstructorShouldRules on FileShouldBuilder {
  /// Requires matching files to declare a constructor named [name].
  HeimdallRule<HeimdallSourceFile> declareConstructor({
    String name = 'new',
    String? className,
  }) {
    return satisfy(ConstructorRule.named(name).fileCondition(className: className));
  }

  /// Requires matching files to not declare a constructor named [name].
  HeimdallRule<HeimdallSourceFile> notDeclareConstructor({
    String name = 'new',
    String? className,
  }) {
    return satisfy(ConstructorRule.named(name).fileCondition(className: className, prohibited: true));
  }

  /// Requires matching files to declare every constructor in [names].
  HeimdallRule<HeimdallSourceFile> declareAllConstructors(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((name) => ConstructorRule.named(name).fileCondition(className: className)),
        description: 'declare all constructors ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }

  /// Requires matching files to declare at least one constructor in [names].
  HeimdallRule<HeimdallSourceFile> declareAnyConstructor(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.anyOf(
        nameList.map((name) => ConstructorRule.named(name).fileCondition(className: className)),
        description: 'declare any constructor ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }

  /// Requires matching files to declare none of the constructors in [names].
  HeimdallRule<HeimdallSourceFile> declareNoConstructors(
    Iterable<String> names, {
    String? className,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.noneOf(
        nameList.map((name) => ConstructorRule.named(name).fileCondition(className: className)),
        description: 'declare no constructors ${nameList.join(', ')}${ConstructorRule.fileScope(className)}',
      ),
    );
  }
}
