// Header added in another checkout.

/// Loads users.
@Deprecated('legacy')
class UserService {
  /// Stores two values.
  int first = 0, second = 0;

  /** Creates a service. */
  UserService();

  /// Loads the current user.
  @Deprecated('legacy')
  void load() {
    print('loading');
  }

  /// Reads a value.
  int get value => first;

  /// Writes a value.
  set value(int next) { first = next; }
}

/** Caches values. */
mixin CacheMixin {}

/// Describes state.
enum LoadState { ready }

/// Extends services.
extension ServiceTools on UserService {
  /// Resets the service.
  void reset() {}
}

/// Wraps an integer.
extension type ServiceId(int value) {}

/// Describes a callback.
typedef Loader = void Function();

/// Loads globally.
void loadGlobal() {}

/// Stores the last result.
int result = 0;
