import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:meta/meta.dart';

/// Shared predicate composition for the typed fluent builders.
@internal
final class PredicateChain<T> with _RuleChainOperator {
  /// Starts with the rule family's default selection.
  PredicateChain(this._all);

  final HeimdallPredicate<T> _all;

  HeimdallPredicate<T>? _predicate;

  /// The default applies only when no explicit predicate has been added.
  HeimdallPredicate<T> get predicate => _predicate ?? _all;

  /// Adds a predicate and consumes the pending operator and negation.
  void add(HeimdallPredicate<T> predicate) {
    final effective = _negated ? predicate.not() : predicate;
    final current = _predicate;

    if (current == null) {
      _predicate = effective;
    } else if (_isOr) {
      _predicate = current.or(effective);
    } else {
      _predicate = current.and(effective);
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

    if (current == null) {
      _condition = effective;
    } else if (_isOr) {
      _condition = current.or(effective);
    } else {
      _condition = current.and(effective);
    }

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
