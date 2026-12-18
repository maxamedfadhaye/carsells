import 'package:image_picker/image_picker.dart';

import 'image_storage_stub.dart'
    if (dart.library.io) 'image_storage_io.dart'
    if (dart.library.js_interop) 'image_storage_web.dart' as implementation;

class ImageStorage {
  static Future<String> persist(XFile image, String prefix) =>
      implementation.persist(image, prefix);
}
