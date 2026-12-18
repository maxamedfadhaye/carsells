import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> persist(XFile image, String prefix) async {
  final root = await getApplicationDocumentsDirectory();
  final directory = Directory(p.join(root.path, 'autohub', 'images'));
  await directory.create(recursive: true);
  final extension = p.extension(image.path).isEmpty
      ? '.jpg'
      : p.extension(image.path);
  final destination = p.join(
    directory.path,
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}$extension',
  );
  return (await File(image.path).copy(destination)).path;
}
