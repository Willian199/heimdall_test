import 'package:pub_semver/pub_semver.dart' as semver;
import 'box.dart';
import 'box.dart' as models;

typedef Clock = DateTime;
typedef LocalClock = Clock;
typedef Release = semver.Version;

class Construction {
  Object direct() => Box();
  Object prefixed() => models.Box();
  Object stored() {
    final build = Box<int>.new;
    return build();
  }

  Object viaSdkAlias() => LocalClock.now();
  Object viaPackage() => semver.Version.parse('1.2.3');
  Object viaPackageAlias() => Release.parse('1.2.3');
  Object realStatic() => semver.Version.primary([semver.Version(1, 2, 3)]);
  Object realMethod(dynamic receiver) => receiver.Box();
}
