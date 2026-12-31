import 'dart:async';
import 'dart:collection';
import 'dart:core';
import 'dart:core' as core;

late Stream<String> _events;
late bool _enabled;
late Never? _absent;
late core.Never? _prefixed;
late Map<String, int> _data;
late HashMap<String, int> _otherMap;
late Queue<int> _otherQueue;

abstract class _Task implements Future<int> {}

late _Task _task;
T _unwrap<T>(FutureOr<T> value) => throw StateError('empty');

class Fields {
  final absentPrefixed = _enabled ? _prefixed : 1;
  final absentLeft = _enabled ? _absent : 1;
  final absentRight = _enabled ? 1 : _absent;
  final throwing = _enabled ? 1 : throw StateError('empty');
  final normalMap = {'x': 1};
  final conditionalMap = {if (_enabled) 'x': 1};
  final loopMap = {for (var i = 0; i < 2; i++) 'x': 1};
  final spreadMap = {..._data};
  final mixedMap = {..._data, 'x': 1};
  final staticIndex = _otherMap['x'];
  final staticFirst = _otherQueue.first;
  final staticFuture = _unwrap(_task);
  final syncFor = () {
    for (final i in _otherQueue) {
      return i;
    }
    return 0;
  }();
  final asyncFor = () async {
    await for (final s in _events) {
      return s;
    }
    return '';
  }();
  final directFuture = _unwrap(Future<int>.value(1));
  final staticAwait = () async => await _task;
}

class Shadow<Never> {
  late Never? value;
  late final shadowed = _enabled ? value : 1;
  final shadowedThrow = _enabled ? 1 : throw StateError('empty');
}
