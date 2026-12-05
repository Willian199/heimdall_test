import '../api/transport.dart' as transport show Packet, pack;

class DeliveryPlan {
  String encode(transport.Packet packet) => transport.pack(packet);
}
