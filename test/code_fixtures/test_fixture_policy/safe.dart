import 'package:heimdall_test/heimdall_test.dart';

// Parsed by the policy test; all writable stores are supplied by the caller.
void safeExamples(FreezeBaselineStore memoryStore) {
  Heimdall.classes().should().beFinal().freeze(store: memoryStore);
  Heimdall.classes().should().beFinal().freeze(
    storePath: 'test/importer_fixtures/freeze/baselines/original.json',
    createIfMissing: false,
    updateMode: FreezeUpdateMode.readOnly,
  );
}
