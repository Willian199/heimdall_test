import 'dart:io';

class Logger {}

class User {
  User(this.logger);

  final Logger logger;

  void load() {
    stdout.writeln('loading');
  }

  void idle() {}
}
