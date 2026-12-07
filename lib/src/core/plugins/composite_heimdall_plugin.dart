import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A policy whose native group contains the groups of its child plugins.
///
/// Extend this class and implement only [plugins]. Children may also be
/// composites; their grouping is preserved during registration.
abstract class CompositeHeimdallPlugin extends HeimdallPlugin {
  /// Creates a composite with a readable group [name].
  const CompositeHeimdallPlugin({required super.name});

  /// Child plugins in declaration order.
  Iterable<HeimdallPlugin> get plugins;

  /// Composites declare child plugins instead of direct rules.
  @override
  @nonVirtual
  Iterable<HeimdallCheck> get rules => const [];
}
