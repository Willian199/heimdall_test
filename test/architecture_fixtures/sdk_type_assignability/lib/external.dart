import 'package:collection/src/priority_queue.dart' as queue;

class PackageFields {
  late queue.HeapPriorityQueue<int> priorityQueue;
}

queue.PriorityQueue<num> packageControl(queue.HeapPriorityQueue<int> value) => value;
