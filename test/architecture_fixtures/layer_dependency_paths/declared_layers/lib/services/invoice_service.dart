import 'package:scoped_layers_fixture/wire/invoice_payload.gen.dart';
import '../diagnostics/trace.g.dart';
import '../support/sequence.dart';

class InvoiceService {
  int issue(InvoicePayload payload) => Sequence().next(payload.number);
}
