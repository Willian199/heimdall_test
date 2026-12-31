import 'package:heimdall_test/heimdall_test.dart';

/// Groups written assignments by lexical binding without contextual promotion.
///
/// Handles assignment expressions and `++`/`--` updates whose target is a simple
/// identifier with a discoverable lexical binding. Property and index writes,
/// unresolved names and other assignment forms are not represented in the output.
///
/// The source model retains this immutable evidence. A later flow query uses it
/// to decide whether writes invalidate promotion at a particular reference;
/// the collector itself computes neither promoted types nor control-flow reachability.
final class FlowWriteCollector {
  /// Produces immutable syntax metadata for storage in the source file model.
  ///
  /// Iterates [expressions] without another AST traversal. Bindings are grouped
  /// by node identity, preserving first-seen binding order and input write order.
  /// Each stored position is the write expression's end offset, not its start.
  /// Both the outer list and each binding's position list are unmodifiable.
  static List<BindingWrites> collectWrites(Iterable<Expression> expressions) {
    final writes = <BindingWrites>[];

    for (final expression in expressions) {
      final target = switch (expression) {
        AssignmentExpression(:final leftHandSide) => leftHandSide,
        PrefixExpression(:final operand, :final operator) ||
        PostfixExpression(:final operand, :final operator) when operator.lexeme == '++' || operator.lexeme == '--' => operand,
        _ => null,
      };

      if (target is! SimpleIdentifier) {
        continue;
      }

      final binding = target.lexicalValueBinding;

      if (binding == null) {
        continue;
      }

      final previous = writes.where((write) => identical(write.binding, binding)).firstOrNull;

      if (previous == null) {
        writes.add((binding: binding, positions: [expression.end]));
      } else {
        previous.positions.add(expression.end);
      }
    }

    return List.unmodifiable([
      for (final write in writes)
        (
          binding: write.binding,
          positions: List<int>.unmodifiable(write.positions),
        ),
    ]);
  }
}
