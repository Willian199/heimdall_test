import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/signatures/sdk_value.dart';
import 'package:heimdall_test/src/library/signatures/signature_type_inference.dart';
import 'package:meta/meta.dart';

/// A written type and the declaration whose namespace resolves its names.
@internal
typedef SignatureTypeReference = ({TypeAnnotation type, CompilationUnitMember origin});

/// Traverses untyped elements with the active signature bindings.
@internal
mixin SignatureCollectionInference on SignatureTypeInference {
  DynamicStatus elementStatus(CollectionElement element, CompilationUnitMember origin) {
    if (element is NullAwareElement) {
      return expressionStatus(element.value, origin);
    }

    if (element is Expression) {
      return expressionStatus(element, origin);
    }

    if (element is MapLiteralEntry) {
      return combineStatuses([expressionStatus(element.key, origin), expressionStatus(element.value, origin)]);
    }

    if (element is SpreadElement) {
      return expressionStatus(element.expression, origin);
    }

    if (element is IfElement) {
      return combineStatuses([
        elementStatus(element.thenElement, origin),
        if (element.elseElement != null) elementStatus(element.elseElement!, origin),
      ]);
    }

    if (element is ForElement) {
      return elementStatus(element.body, origin);
    }

    return DynamicStatus.unknown;
  }
}
