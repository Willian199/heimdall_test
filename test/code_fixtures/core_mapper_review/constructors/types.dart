extension type const Token.named(int rawValue) {
  const Token.empty() : this.named(0);
  factory Token.parse(String text) => Token.named(int.parse(text));
}

extension type const Hidden._(int secret) {}

extension type Label(String label) {}

class Implicit {}

class Document {
  Document({required this.title});

  final String title;

  Document rename({required String title}) => Document(title: title);

  Document reset({required String title}) => Document(title: 'Untitled');
}

class Consumer {
  Token create() => Token.named(42);

  void run() {
    void local(int localOnly) {}
    local(0);
  }
}
