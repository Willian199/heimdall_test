import 'repository_options.dart';
import '../application/user_service.dart';
import '../domain/user.dart';

class UserRepository {
  UserRepository(this.options, this.service, this.user);

  final RepositoryOptions options;
  final UserService service;
  final User user;
}
