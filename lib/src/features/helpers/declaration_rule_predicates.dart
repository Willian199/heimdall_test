import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';

/// Matches declarations assignable to [typeName], including inherited types.
HeimdallPredicate<HeimdallDeclaration> classAssignableTo(String typeName) {
  return HeimdallPredicate(
    'are assignable to $typeName',
    (item, project) => TypeAssignability.isModelAssignableTo(item, typeName, project),
  );
}

/// Matches declarations assignable to a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameEndingWith(
  String suffix,
) {
  return HeimdallPredicate(
    'are assignable to type name ending with $suffix',
    (item, project) => item.isAssignableToTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

/// Matches declarations that are assignable to a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameStartingWith(String prefix, {String? description}) {
  return HeimdallPredicate(
    description ?? 'are assignable to type name starting with $prefix',
    (item, project) => item.isAssignableToTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}

/// Matches declarations that are assignable to a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameMatching(RegExp pattern, {String? description}) {
  return HeimdallPredicate(
    description ?? 'are assignable to type name matching ${pattern.displayPattern}',
    (item, project) => item.isAssignableToTypeNamedWhere(project, pattern.hasMatch),
  );
}

/// Matches declarations extending [typeName].
HeimdallPredicate<HeimdallDeclaration> classExtends(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
  return HeimdallPredicate(
    'extend $typeName',
    (item, project) => TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'extends', resolution: resolution),
  );
}

/// Matches declarations extending a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameEndingWith(
  String suffix,
) {
  return HeimdallPredicate(
    'extend type name ending with $suffix',
    (item, project) => item.extendsTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

/// Matches declarations that extend a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'extend type name matching ${pattern.displayPattern}',
    (item, project) => item.extendsTypeNamedWhere(project, pattern.hasMatch),
  );
}

/// Matches declarations extending a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameStartingWith(
  String prefix,
) {
  return HeimdallPredicate(
    'extend type name starting with $prefix',
    (item, project) => item.extendsTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}

/// Matches declarations implementing [typeName].
HeimdallPredicate<HeimdallDeclaration> classImplements(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
  return HeimdallPredicate(
    'implement $typeName',
    (item, project) => TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'implements', resolution: resolution),
  );
}

/// Matches declarations implementing a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameEndingWith(
  String suffix,
) {
  return HeimdallPredicate(
    'implement type name ending with $suffix',
    (item, project) => item.implementsTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

/// Matches declarations that implement a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameStartingWith(String prefix) {
  return HeimdallPredicate(
    'implement type name starting with $prefix',
    (item, project) => item.implementsTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}

/// Matches declarations that implement a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'implement type name matching ${pattern.displayPattern}',
    (item, project) => item.implementsTypeNamedWhere(project, pattern.hasMatch),
  );
}

/// Matches declarations applying the mixin [typeName].
HeimdallPredicate<HeimdallDeclaration> classMixesIn(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
  return HeimdallPredicate(
    'mixin $typeName',
    (item, project) => TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'mixins', resolution: resolution),
  );
}

/// Matches declarations applying a mixin whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameEndingWith(
  String suffix,
) {
  return HeimdallPredicate(
    'mixin type name ending with $suffix',
    (item, project) => item.mixesInTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

/// Matches declarations that apply a mixin whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameMatching(RegExp pattern, {String? description}) {
  return HeimdallPredicate(
    description ?? 'apply a mixin with type name matching ${pattern.displayPattern}',
    (item, project) => item.mixesInTypeNamedWhere(project, pattern.hasMatch),
  );
}

/// Matches declarations applying a mixin whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameStartingWith(
  String prefix,
) {
  return HeimdallPredicate(
    'mixin type name starting with $prefix',
    (item, project) => item.mixesInTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix)),
  );
}
