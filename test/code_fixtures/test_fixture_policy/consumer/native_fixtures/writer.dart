import 'dart:io';

// Parsed by the policy test; never executed.
void writeExample() => File('generated.txt').writeAsStringSync('unsafe');
