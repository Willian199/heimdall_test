class Tag {
  const Tag(this.name);

  final String name;
}

@Tag('declaration')
class MemberMetadata<T> {
  const MemberMetadata(this.first, this.second);

  const MemberMetadata.empty() : first = null, second = null;

  @Tag('field')
  final List<T>? first, second;

  @Tag('method')
  List<T>? call(
    int positional, {
    required bool requiredName,
    String? optional,
  }) => first;
}

@Tag('function')
int metadataFunction(int value) => value;

typedef MetadataCallback = void Function(int value);
