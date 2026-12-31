class Token {}

class Root<T> {}

class CallbackBase extends Root<Token Function()> {}

class ParameterBase extends Root<void Function(Token)> {}

class RecordBase extends Root<({Token value})> {}
