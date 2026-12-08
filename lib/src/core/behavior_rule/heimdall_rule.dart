import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:meta/meta.dart';

/// Selects the items a rule evaluates from a project.
typedef Selector<T> = Iterable<T> Function(HeimdallProject project);

/// Executable Heimdall rule.
///
/// A rule selects items, filters them with a predicate, evaluates a condition,
/// and returns a [HeimdallReport]. Most users obtain rules from the fluent DSL
/// rather than constructing this class directly.
final class HeimdallRule<T> {
  /// Creates a rule from the selector, predicate, and condition pieces.
  HeimdallRule({
    required this.selector,
    required this.predicate,
    required this.condition,
    String? customDescription,
    String? descriptionPrefix,
    this.continuationContext,
    this.inverted = false,
    this.failOnEmptySelection = true,
  }) : description = customDescription ?? _ruleDescription(descriptionPrefix, condition),
       descriptionPrefix = descriptionPrefix ?? customDescription;

  /// Human-readable rule description.
  final String description;

  /// Description prefix used when this rule is continued with another condition.
  @internal
  final String? descriptionPrefix;

  /// Internal context used by condition-chain builders.
  @internal
  final MemberSelection? continuationContext;

  /// Selects candidate items from a project.
  ///
  /// Internal infrastructure for rule evaluation and DSL continuations. This
  /// does not apply [predicate] or evaluate [condition]; use [check] to run a rule.
  @internal
  final Selector<T> selector;

  /// Filters selected candidates.
  @internal
  final HeimdallPredicate<T> predicate;

  /// Checks each matching item.
  @internal
  final HeimdallCondition<T> condition;

  /// When `true`, satisfying the condition is considered a failure.
  ///
  /// This is how `Heimdall.noFiles()`, `noClasses()`, and related entry points
  /// express "no selected item should match this condition".
  final bool inverted;

  /// Controls whether an empty selector or predicate result should fail.
  ///
  /// This local setting is also gated by
  /// [HeimdallConfiguration.failOnEmptySelection].
  final bool failOnEmptySelection;

  /// Runs this rule against [project].
  ///
  /// Evaluates the condition once for each candidate accepted by the predicate.
  /// The report's `checkedCount` counts those accepted items, including items
  /// that pass; it does not count all candidates or individual findings.
  ///
  /// Empty candidate and predicate results produce a finding when both this
  /// rule and [HeimdallConfiguration.failOnEmptySelection] require a selection.
  /// [HeimdallConfiguration.ignoredViolationPatterns] then filters finding text.
  ///
  /// Violations are returned rather than thrown. Call the report's
  /// `assertNoFindings()` to fail a test. Exceptions from selectors, predicates
  /// or conditions still propagate to the caller.
  HeimdallReport check(HeimdallProject project) {
    final findings = <HeimdallValidationInfo>[];
    var candidateCount = 0;
    var selectedCount = 0;

    for (final item in selector(project)) {
      candidateCount++;
      if (!predicate.test(item, project)) {
        continue;
      }

      selectedCount++;
      final result = condition.evaluate(item, project);
      if (inverted) {
        findings.addAll(
          condition.unexpectedPassFindingsFrom(
            result,
            'must ${condition.description.negateDescription(parenthesize: false)}',
          ),
        );
      } else {
        findings.addAll(condition.findingsFrom(result));
      }
    }

    if (selectedCount == 0 && failOnEmptySelection && HeimdallConfiguration.failOnEmptySelection) {
      findings.add(
        HeimdallValidationInfo(
          message: candidateCount == 0
              ? 'Rule selector returned no items.'
              : 'Rule .that() predicate matched no items. Predicate: ${predicate.description}',
        ),
      );
    }

    if (HeimdallConfiguration.ignoredViolationPatterns.isNotEmpty) {
      findings.removeWhere((finding) => HeimdallConfiguration.ignores(finding.toString()));
    }

    return HeimdallReport.evaluated(
      description: description,
      checkedCount: selectedCount,
      findings: findings,
      failOnEmptySelection: failOnEmptySelection,
    );
  }

  /// Returns a copy with [reason] appended to its generated description.
  ///
  /// Changes the explanation in reports, not selection or validation. Retain
  /// the returned rule or continue its fluent chain; the original is unchanged.
  HeimdallRule<T> because(String reason) {
    return HeimdallRule(
      customDescription: '$description, because $reason',
      descriptionPrefix: '${descriptionPrefix ?? description}, because $reason',
      continuationContext: continuationContext,
      selector: selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: failOnEmptySelection,
    );
  }

  /// Returns a copy with a custom [description].
  ///
  /// Renames the rule in reports without changing what it checks. The returned
  /// rule uses this description as the prefix if more conditions are chained.
  HeimdallRule<T> as(String description) {
    return HeimdallRule(
      customDescription: description,
      descriptionPrefix: description,
      continuationContext: continuationContext,
      selector: selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: failOnEmptySelection,
    );
  }

  /// Returns a copy that allows this rule to select no items.
  ///
  /// Equivalent to `failOnEmpty(false)`. No candidates or no predicate matches
  /// can then pass without an empty-selection finding. If items are selected,
  /// all their conditions are still evaluated and violations remain visible.
  /// This setting does not permit a selected item to lack a dependency, member
  /// or other property required by its condition.
  HeimdallRule<T> allowEmpty() => failOnEmpty(false);

  /// Returns a copy with explicit empty-selection behavior.
  ///
  /// `false` permits an empty selector or predicate result. `true` requires at
  /// least one selected item only while
  /// [HeimdallConfiguration.failOnEmptySelection] is also `true`; a local setting
  /// cannot override a globally disabled empty-selection check.
  HeimdallRule<T> failOnEmpty(bool value) {
    return HeimdallRule(
      customDescription: description,
      descriptionPrefix: descriptionPrefix,
      continuationContext: continuationContext,
      selector: selector,
      predicate: predicate,
      condition: condition,
      inverted: inverted,
      failOnEmptySelection: value,
    );
  }
}

String _ruleDescription<T>(
  String? descriptionPrefix,
  HeimdallCondition<T> condition,
) {
  final prefix = descriptionPrefix ?? 'items';
  return '$prefix should ${condition.description}';
}
