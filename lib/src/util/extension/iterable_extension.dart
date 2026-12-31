/// Shared queries for [Iterable] nodes.
extension IterableExtension<T> on Iterable<T> {
  /// Converts this iterable to a list and rejects empty values.
  List<T> toNonEmptyList(String name) {
    final list = toList();

    if (list.isEmpty) {
      throw ArgumentError.value(this, name, 'must not be empty');
    }

    return list;
  }

  /// Copies the elements into an immutable list.
  List<T> toImmutableList() => List.unmodifiable(this);

  /// Returns the first item or null, consuming the iterable only once.
  T? get firstOrNull {
    final iterator = this.iterator;

    if (!iterator.moveNext()) {
      return null;
    }

    return iterator.current;
  }
}
