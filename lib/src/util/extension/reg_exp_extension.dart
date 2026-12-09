/// Readable descriptions of regular expressions used by rule diagnostics.
extension RegExpExtension on RegExp {
  /// Source pattern with any nondefault flags, without a runtime type prefix.
  String get displayPattern {
    final flags = '${isCaseSensitive ? '' : 'i'}${isMultiLine ? 'm' : ''}${isDotAll ? 's' : ''}${isUnicode ? 'u' : ''}';
    return flags.isEmpty ? pattern : '$pattern (flags: $flags)';
  }
}
