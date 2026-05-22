import 'package:flutter/foundation.dart';
void main() {
  var d1 = DateTime(2026, 0);
  var d2 = DateTime(2026, -1);
  var d3 = DateTime(2026, 4 - 4);
  var d4 = DateTime(2026, 4 - 16);
  debugPrint("$d1 $d2 $d3 $d4");
}
