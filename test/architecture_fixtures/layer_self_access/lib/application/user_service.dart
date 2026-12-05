import 'service_options.dart';
import '../domain/user.dart';

class UserService {
  UserService(this.options, this.user);

  final ServiceOptions options;
  final User user;
}
