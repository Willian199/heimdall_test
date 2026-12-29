import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/signatures/sdk_value.dart';
import 'package:heimdall_test/src/library/signatures/signature_type_inference.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:meta/meta.dart';

/// Combines concrete and interface signatures with the current type bindings.
@internal
mixin InheritedSignatureInference on SignatureTypeInference {
  DynamicStatus methodReturnStatus(MethodDeclaration method, CompilationUnitMember origin, {HeimdallDeclaration? owner});

  DynamicStatus? inheritedSignature(
    MethodDeclaration method,
    FormalParameter? parameter,
    HeimdallDeclaration model,
  ) {
    final origin = model.node;
    final parents = model.memberLookupParentTypes;

    if (parents.isEmpty) {
      return null;
    }

    final matches = <DynamicStatus>[];
    var inheritedFound = false;

    for (final type in parents) {
      final interface = type.parent is ImplementsClause || type.parent is MixinOnClause;

      if (inheritedFound && !interface) {
        continue;
      }

      var found = false;
      final status = inParent(
        type,
        origin,
        (parent) {
          if (!activeDeclarations.add(parent.node)) {
            return DynamicStatus.unknown;
          }

          try {
            final inherited = parent.methods
                .where(
                  (candidate) =>
                      candidate.name.lexeme == method.name.lexeme &&
                      !candidate.isStatic &&
                      candidate.isSetter == method.isSetter &&
                      candidate.isGetter == method.isGetter,
                )
                .firstOrNull;
            if (inherited == null) {
              if (type.parent is WithClause) {
                return DynamicStatus.unknown;
              }

              final ancestor = inheritedSignature(method, parameter, parent);
              found |= ancestor != null;
              return ancestor ?? DynamicStatus.unknown;
            }
            found = true;

            if (parameter == null) {
              return methodReturnStatus(inherited, parent.node, owner: parent);
            }

            final sourceParameters = method.parameters?.parameters ?? const <FormalParameter>[];
            final targetParameters = inherited.parameters?.parameters ?? const <FormalParameter>[];
            final target = targetParameters.correspondingParameter(parameter, sourceParameters);

            return target == null ? DynamicStatus.unknown : parameterStatus(target, parent.node, member: inherited, owner: parent);
          } finally {
            activeDeclarations.remove(parent.node);
          }
        },
        referenceSignature: (reference) {
          final arguments =
              mixinArgumentStatuses(type, origin, reference)?.statuses ??
              type.typeArguments?.arguments.map((argument) => typeStatus(argument, origin)).toList();
          final status = referenceSignatures.inheritedSignature(reference, arguments, method, parameter, searchParents: type.parent is! WithClause);
          found |= status != null;
          return status;
        },
      );

      if (found) {
        matches.add(status);
        inheritedFound |= !interface;
      }
    }

    // Interface return inference selects a more precise signature when a
    // concrete return and dynamic both apply. Parameter inference is contravariant.
    if (matches.isEmpty) {
      return null;
    }

    if (parameter == null && matches.contains(DynamicStatus.known)) {
      return DynamicStatus.known;
    }

    return combineStatuses(matches);
  }
}
