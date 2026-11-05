import 'package:image_picker/image_picker.dart';

import '../domain/photo_picker.dart';

/// The platform camera and gallery. On Android 13+ the gallery is the system photo picker, so no
/// storage permission is needed; the camera goes through the camera app's intent.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2048,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    return file?.path;
  }
}
