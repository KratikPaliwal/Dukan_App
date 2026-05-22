import 'package:flutter/foundation.dart';
import 'package:translator/translator.dart';

void main() async {
  final translator = GoogleTranslator();
  try {
    var translation = await translator.translate("Kratik Paliwal", from: 'en', to: 'hi');
    debugPrint("Success: ${translation.text}");
  } catch (e) {
    debugPrint("Error: $e");
  }
}
