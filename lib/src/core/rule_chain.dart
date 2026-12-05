import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:meta/meta.dart';

/// Shared predicate composition for the typed fluent builders.
@internal
final class PredicateChain<T> {
  /// Starts with the rule family's default selection.
  PredicateChain(this._all) : predicate = _all;

  final HeimdallPredicate<T> _all;

  /// Selection accumulated so far.
  HeimdallPredicate<T> predicate;

  /// Operator applied to the next predicate.
  final next = RuleChainOperator();

  /// Adds a predicate and consumes the pending operator and negation.
  void add(HeimdallPredicate<T> predicate) {
    final effective = next.negated ? predicate.not() : predicate;
    if (this.predicate == _all && !next.isOr) {
      this.predicate = effective;
    } else {
      this.predicate = next.isOr ? this.predicate.or(effective) : this.predicate.and(effective);
    }
    next.reset();
  }
}

/// Shared condition composition, including continuation of an existing rule.
@internal
final class ConditionChain<T> {
  /// Starts a new condition chain or continues [condition].
  ConditionChain({HeimdallCondition<T>? condition, bool useOr = false}) : _condition = condition {
    next.isOr = useOr;
  }

  HeimdallCondition<T>? _condition;

  /// Operator applied to the next condition.
  final next = RuleChainOperator();

  /// Completed condition; a rule must have at least one condition.
  HeimdallCondition<T> get condition => _condition ?? (throw StateError('A rule needs at least one condition.'));

  /// Adds a condition while preserving its findings and evaluation semantics.
  void add(HeimdallCondition<T> condition) {
    final effective = next.negated ? condition.not() : condition;
    final current = _condition;
    _condition = current == null
        ? effective
        : next.isOr
        ? current.or(effective)
        : current.and(effective);
    next.reset();
  }
}

/// Pending fluent operator, consumed by the next predicate or condition.
@internal
final class RuleChainOperator {
  /// Whether the next term is an alternative to the existing chain.
  bool isOr = false;

  /// Whether the next term is negated.
  bool get negated => _negated;
  bool _negated = false;

  /// Marks only the next term as negated.
  void negate() {
    assert(!_negated, 'not() called twice in sequence');
    _negated = true;
  }

  /// Restores the default conjunction after adding a term.
  void reset() {
    isOr = false;
    _negated = false;
  }
}
