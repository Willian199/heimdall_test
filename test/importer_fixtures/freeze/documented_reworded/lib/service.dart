/// Updated: Loads users.
@Deprecated('legacy')
class UserService {
  /// Updated: Stores two values.
  int first = 0, second = 0;

  /** Creates the service. */
  UserService();

  /// Updated: Loads the current user.
  @Deprecated('legacy')
  void load() {
    print('loading');
  }

  /// Updated: Reads a value.
  int get value => first;

  /// Updated: Writes a value.
  set value(int next) { first = next; }
}

/** Caches all values. */
mixin CacheMixin {}

/// Updated: Describes state.
enum LoadState { ready }

/// Updated: Extends services.
extension ServiceTools on UserService {
  /// Updated: Resets the service.
  void reset() {}
}

/// Updated: Wraps an integer.
extension type ServiceId(int value) {}

/// Updated: Describes a callback.
typedef Loader = void Function();

/// Updated: Loads globally.
void loadGlobal() {}

/// Updated: Stores the last result.
int result = 0;
