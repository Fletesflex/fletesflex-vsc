import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Longest side a picked photo is shrunk to before it's shown or uploaded.
const int photoMaxDimension = 1280;

const int _jpegQuality = 85;

/// A photo picked from the camera or gallery, already shrunk and
/// re-encoded as JPEG so it's safe to preview and upload on any platform.
class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Opens the camera or gallery (per [source]), then shrinks the result so
/// its longest side is at most [photoMaxDimension] px. Returns null if the
/// user cancels or the file isn't a readable image.
///
/// The shrink step runs in Dart (the `image` package) instead of relying on
/// `ImagePicker`'s own `maxWidth`/`maxHeight`, which `image_picker_for_web`
/// ignores — this way web, Android and iOS all end up with the same size.
Future<PickedPhoto?> pickAndResizePhoto(
  ImageSource source, {
  CameraDevice preferredCameraDevice = CameraDevice.rear,
}) async {
  final picked = await ImagePicker().pickImage(
    source: source,
    preferredCameraDevice: preferredCameraDevice,
  );
  if (picked == null) return null;

  final original = await picked.readAsBytes();
  final decoded = img.decodeImage(original);
  if (decoded == null) return null;

  final needsResize =
      decoded.width > photoMaxDimension || decoded.height > photoMaxDimension;
  final resized = needsResize
      ? img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? photoMaxDimension : null,
          height: decoded.height > decoded.width ? photoMaxDimension : null,
        )
      : decoded;

  final jpeg = img.encodeJpg(resized, quality: _jpegQuality);
  return PickedPhoto(
    bytes: Uint8List.fromList(jpeg),
    width: resized.width,
    height: resized.height,
  );
}
