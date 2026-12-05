import 'dart:io';

import 'package:path/path.dart' as p;

/// Reads and writes the serialized baseline used by a frozen rule.
///
/// Return null when no baseline exists. Implementations must replace the whole
/// content in [write]; validation and matching belong to the freeze wrapper.
abstract interface class FreezeBaselineStore {
  /// Identifies this store in errors, for example a file path or cache key.
  String get description;

  /// Returns the stored JSON, or null when the baseline has not been created.
  String? read();

  /// Replaces the stored JSON. Throw on failure rather than accepting a partial write.
  void write(String content);
}

/// Stores a baseline in a JSON file, replacing it through a flushed staging file.
///
/// Relative [path] values use the process working directory. No files are read
/// or created by the constructor. Use one writer per path at a time.
final class JsonFileFreezeStore implements FreezeBaselineStore {
  /// Selects the baseline file. Its parent is created only when [write] runs.
  const JsonFileFreezeStore(this.path);

  /// Destination for the serialized baseline, including its filename.
  final String path;

  @override
  String get description => path;

  @override
  String? read() {
    final file = File(path);
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  @override
  void write(String content) {
    final file = File(path).absolute;
    file.parent.createSync(recursive: true);
    final staging = file.parent.createTempSync('.heimdall-freeze-');
    final temporary = File(p.join(staging.path, 'baseline.json'));
    try {
      temporary
        ..writeAsStringSync(content, flush: true)
        ..renameSync(file.path);
    } finally {
      if (temporary.existsSync()) {
        temporary.deleteSync();
      }
      staging.deleteSync();
    }
  }
}
