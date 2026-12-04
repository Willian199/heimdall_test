import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:heimdall_test/heimdall_test.dart';

// Parsed by the policy test; never imported or executed by a test.
void unsafeExamples() {
  final fileFactory = File.new;
  final directoryFactory = Directory.new;
  final snapshotFactory = HeimdallProject.new;
  final parser = parseString;
  fileFactory('generated.dart').openWrite();
  directoryFactory('temporary').renameSync('renamed');
  Heimdall.classes().should().beFinal().freeze(store: null, storePath: 'baseline.json');
}
