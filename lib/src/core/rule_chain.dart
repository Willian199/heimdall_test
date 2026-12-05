import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:meta/meta.dart';

/// Shared predicate composition for the typed fluent builders.
@internal
final class PredicateChain<T> with _RuleChainOperator {
  /// Starts with the rule family's default selection.
  PredicateChain(this._all) : predicate = _all;

  final HeimdallPredicate<T> _all;

  /// Selection accumulated so far.
  HeimdallPredicate<T> predicate;

  /// Adds a predicate and consumes the pending operator and negation.
  void add(HeimdallPredicate<T> predicate) {
    final effective = _negated ? predicate.not() : predicate;
    if (this.predicate == _all && !_isOr) {
      this.predicate = effective;
    } else {
      this.predicate = _isOr ? this.predicate.or(effective) : this.predicate.and(effective);
    }
    reset();
  }
}

/// Shared condition composition, including continuation of an existing rule.
@internal
final class ConditionChain<T> with _RuleChainOperator {
  /// Starts a new condition chain or continues [condition].
  ConditionChain({HeimdallCondition<T>? condition, bool useOr = false}) : _condition = condition {
    _isOr = useOr;
  }

  HeimdallCondition<T>? _condition;

  /// Completed condition; a rule must have at least one condition.
  HeimdallCondition<T> get condition => _condition ?? (throw StateError('A rule needs at least one condition.'));

  /// Adds a condition while preserving its findings and evaluation semantics.
  void add(HeimdallCondition<T> condition) {
    final effective = _negated ? condition.not() : condition;
    final current = _condition;
    _condition = current == null
        ? effective
        : _isOr
        ? current.or(effective)
        : current.and(effective);
    reset();
  }
}

/// Pending fluent operator, consumed by the next predicate or condition.
mixin _RuleChainOperator {
  bool _isOr = false;
  bool _negated = false;

  /// Combines the next term with logical `and`.
  _RuleChainOperator and() {
    _isOr = false;
    return this;
  }

  /// Combines the next term with logical `or`.
  _RuleChainOperator or() {
    _isOr = true;
    return this;
  }

  /// Marks only the next term as negated.
  _RuleChainOperator negate() {
    assert(!_negated, 'not() called twice in sequence');
    _negated = true;
    return this;
  }

  /// Restores the default conjunction after adding a term.
  void reset() {
    _isOr = false;
    _negated = false;
  }
}
