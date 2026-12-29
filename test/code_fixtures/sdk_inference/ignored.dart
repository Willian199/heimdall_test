import 'dart:core';
import 'dart:core' as core;

late dynamic _value;
late bool _enabled;
late Map<String, dynamic> _map;

final plain = () => {'x': _value};
final conditional = () => {if (_enabled) 'x': _value};
final repeated = () => {for (var i = 0; i < 2; i++) 'x': _value};
final spread = () => {..._map};
final set = () => {_value};
final prefixed = () => core.Map<String, dynamic>();
final unprefixed = () => Map<String, dynamic>();
