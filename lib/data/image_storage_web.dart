import 'dart:convert';

import 'package:image_picker/image_picker.dart';

Future<String> persist(XFile image, String prefix) async {
  final mimeType = image.mimeType ?? 'image/jpeg';
  return 'data:$mimeType;base64,${base64Encode(await image.readAsBytes())}';
}
