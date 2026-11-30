import 'reference/lib/export_shadows.dart' as exported;
import 'reference/lib/import_shadows.dart' as imported;

Object setterExportType() => exported.SetterToken<int>();
Object setterImportType() => imported.makeSetterToken();
