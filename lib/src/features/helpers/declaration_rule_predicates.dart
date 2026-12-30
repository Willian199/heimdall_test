import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';

/// Matches declarations assignable to [typeName], including inherited types.
HeimdallPredicate<HeimdallDeclaration> classAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => TypeAssignability.isModelAssignableTo(item, typeName, project, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations assignable to a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are assignable to type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) =>
        item.isAssignableToTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that are assignable to a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  String? description,
}) {
  return HeimdallPredicate(
    (description ?? 'are assignable to type name starting with $prefix').withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) =>
        item.isAssignableToTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that are assignable to a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classAssignableToTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  String? description,
}) {
  return HeimdallPredicate(
    (description ?? 'are assignable to type name matching ${pattern.displayPattern}').withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.isAssignableToTypeNamedWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Keeps the origin constraint visible in individual and composite reports.
String relationshipDescription(String label, TypeResolution resolution, String? fromPackage) =>
    label.withPackageOrigin(fromPackage, resolution: resolution);

/// Matches declarations extending [typeName].
HeimdallPredicate<HeimdallDeclaration> classExtends(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
  return HeimdallPredicate(
    relationshipDescription('extend $typeName', resolution, fromPackage),
    (item, project) =>
        TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'extends', resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations extending a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('extend type name ending with $suffix', resolution, fromPackage),
    (item, project) => item.extendsTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that extend a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('extend type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => item.extendsTypeNamedWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations extending a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classExtendsTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('extend type name starting with $prefix', resolution, fromPackage),
    (item, project) =>
        item.extendsTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations implementing [typeName].
HeimdallPredicate<HeimdallDeclaration> classImplements(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
  return HeimdallPredicate(
    relationshipDescription('implement $typeName', resolution, fromPackage),
    (item, project) =>
        TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'implements', resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations implementing a type whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('implement type name ending with $suffix', resolution, fromPackage),
    (item, project) =>
        item.implementsTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that implement a type whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('implement type name starting with $prefix', resolution, fromPackage),
    (item, project) =>
        item.implementsTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that implement a type whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classImplementsTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('implement type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => item.implementsTypeNamedWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations applying the mixin [typeName].
HeimdallPredicate<HeimdallDeclaration> classMixesIn(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
  return HeimdallPredicate(
    relationshipDescription('mixin $typeName', resolution, fromPackage),
    (item, project) =>
        TypeAssignability.modelHasRelationship(item, typeName, project, relationship: 'mixins', resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations applying a mixin whose name ends with [suffix].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('mixin type name ending with $suffix', resolution, fromPackage),
    (item, project) => item.mixesInTypeNamedWhere(project, (typeName) => typeName.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations that apply a mixin whose name matches [pattern].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  String? description,
}) {
  return HeimdallPredicate(
    relationshipDescription(description ?? 'apply a mixin with type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => item.mixesInTypeNamedWhere(project, pattern.hasMatch, resolution: resolution, fromPackage: fromPackage),
  );
}

/// Matches declarations applying a mixin whose name starts with [prefix].
HeimdallPredicate<HeimdallDeclaration> classMixesInTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    relationshipDescription('mixin type name starting with $prefix', resolution, fromPackage),
    (item, project) =>
        item.mixesInTypeNamedWhere(project, (typeName) => typeName.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
  );
}
