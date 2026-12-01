import 'lib/ambiguous.dart';
import 'lib/external.dart';
import 'lib/filtered.dart';
import 'lib/native_extensions.dart';
import 'lib/shadowed.dart';
import 'lib/types.dart';

export 'lib/shadowed.dart' show rejectsLocalItems;

void main() {
  lengthThroughAlias;
  inheritedLength;
  AmbiguousContext();
  PackageFields();
  FilteredFields();
  ShadowedFields();
  SdkFields();
}
