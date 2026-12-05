import 'package:review_reference/review_bridge.dart' as external;

@external.forwardedAnnotation
class ExternalAnnotation {}

class Values {
  final notExported = external.annotation;
}
