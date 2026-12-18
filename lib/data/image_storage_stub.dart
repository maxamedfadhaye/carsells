import 'package:image_picker/image_picker.dart';

Future<String> persist(XFile image, String prefix) =>
    Future.error(UnsupportedError('Image storage is not supported on this platform.'));
