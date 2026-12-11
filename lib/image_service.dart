import 'dart:typed_data';

import 'package:image/image.dart' as image;

class ProcessedPhoto {
  final Uint8List full;
  final Uint8List thumbnail;

  const ProcessedPhoto({required this.full, required this.thumbnail});
}

/// Runs through Flutter's compute() so decode, rotation, resize and JPEG encoding
/// do not block the UI isolate.
ProcessedPhoto processOutfitPhoto(Uint8List input) {
  final decoded = image.decodeImage(input);
  if (decoded == null) {
    throw const FormatException(
      'The photo could not be decoded. Please retake it.',
    );
  }
  final oriented = image.bakeOrientation(decoded);
  final full = _resizeToMax(oriented, 1280);
  final thumbnail = _resizeToMax(full, 420);
  return ProcessedPhoto(
    full: Uint8List.fromList(image.encodeJpg(full, quality: 85)),
    thumbnail: Uint8List.fromList(image.encodeJpg(thumbnail, quality: 80)),
  );
}

image.Image _resizeToMax(image.Image source, int maximum) {
  final longest = source.width > source.height ? source.width : source.height;
  if (longest <= maximum) return source;
  final scale = maximum / longest;
  return image.copyResize(
    source,
    width: (source.width * scale).round(),
    height: (source.height * scale).round(),
    interpolation: image.Interpolation.average,
  );
}
