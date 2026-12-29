// Exercise final local bindings even when the initializer is constant.
// ignore_for_file: prefer_const_declarations

import 'dart:async' as async;

import 'box.dart';
import 'box.dart' as models;

class Calls {
  int number() => int.parse('42');
  DateTime date() => DateTime.parse('2026-12-01');
  DateTime now() => DateTime.now();
  async.Future<List<int>> waitForAll() => async.Future.wait<int>([]);
  async.Future<int> value() => async.Future<int>.value(42);

  Box<int> createBox() {
    final create = Box<int>.new;
    return create();
  }

  Box<String> createNamedBox() {
    final create = models.Box<String>.named;
    return create();
  }

  Box<int> createPrefixedBox() {
    final create = models.Box.named;
    return create<int>();
  }

  async.Future<int> createFuture() {
    final create = async.Future<int>.value;
    return create(42);
  }

  Box<int> Function() unused() {
    final create = Box<int>.new;
    return create;
  }

  int storedParse() {
    final parse = int.parse;
    return parse('42');
  }
}
