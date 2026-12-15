import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

// Image preprocessing for the AI models.
class ImagePreProcessor {
  static const int inputSize = 224;

  /// Converts an image to the model tensor.
  /// CLAHE is optional and disabled by default to preserve the original
  /// model input distribution unless the user enables enhancement.
  static Future<List<List<List<List<double>>>>> processImageAsTensor(
    String imagePath, {
    bool enhance = false,
  }) async {
    return compute(
      _processInternal,
      <String, Object>{
        'path': imagePath,
        'enhance': enhance,
      },
    );
  }

  static List<List<List<List<double>>>> _processInternal(
    Map<String, Object> arguments,
  ) {
    final path = arguments['path']! as String;
    final enhance = arguments['enhance']! as bool;

    final bytes = File(path).readAsBytesSync();
    final decodedImage = img.decodeImage(bytes);
    if (decodedImage == null) {
      throw Exception('تعذرت قراءة الصورة');
    }

    img.Image resizedImage = img.copyResize(
      decodedImage,
      width: inputSize,
      height: inputSize,
    );

    if (enhance) {
      resizedImage = _applyClahe(resizedImage);
    }

    // The model includes preprocess_input internally, so RGB values
    // remain in the 0-255 range.
    return List.generate(
      1,
      (i) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final pixel = resizedImage.getPixel(x, y);
          return [
            pixel.r.toDouble(),
            pixel.g.toDouble(),
            pixel.b.toDouble(),
          ];
        }),
      ),
    );
  }

  /// Contrast Limited Adaptive Histogram Equalization.
  ///
  /// Uses an 8x8 tile grid, a conservative clip limit of 2.0, and
  /// bilinear interpolation between neighboring tile lookup tables.
  /// Luminance is enhanced while RGB channel relationships are retained.
  static img.Image _applyClahe(img.Image source) {
    const tilesX = 8;
    const tilesY = 8;
    const clipLimit = 2.0;
    const histogramSize = 256;

    final tileLuts = List.generate(
      tilesY,
      (_) => List.generate(
        tilesX,
        (_) => List<int>.filled(histogramSize, 0),
      ),
    );

    for (var tileY = 0; tileY < tilesY; tileY++) {
      final startY = (tileY * source.height / tilesY).floor();
      final endY = ((tileY + 1) * source.height / tilesY).floor();

      for (var tileX = 0; tileX < tilesX; tileX++) {
        final startX = (tileX * source.width / tilesX).floor();
        final endX = ((tileX + 1) * source.width / tilesX).floor();
        final histogram = List<int>.filled(histogramSize, 0);
        final pixelCount = (endX - startX) * (endY - startY);

        for (var y = startY; y < endY; y++) {
          for (var x = startX; x < endX; x++) {
            final pixel = source.getPixel(x, y);
            final luminance =
                (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b)
                    .round()
                    .clamp(0, 255)
                    .toInt();
            histogram[luminance]++;
          }
        }

        final maximumCount =
            (clipLimit * pixelCount / histogramSize)
                .round()
                .clamp(1, pixelCount)
                .toInt();
        var excess = 0;

        for (var i = 0; i < histogramSize; i++) {
          if (histogram[i] > maximumCount) {
            excess += histogram[i] - maximumCount;
            histogram[i] = maximumCount;
          }
        }

        final redistributed = excess ~/ histogramSize;
        final remainder = excess % histogramSize;
        for (var i = 0; i < histogramSize; i++) {
          histogram[i] += redistributed + (i < remainder ? 1 : 0);
        }

        var cumulative = 0;
        var firstNonZero = 0;
        for (var i = 0; i < histogramSize; i++) {
          cumulative += histogram[i];
          if (histogram[i] > 0) {
            firstNonZero = cumulative;
            break;
          }
        }

        cumulative = 0;
        final denominator = pixelCount - firstNonZero;
        final lut = tileLuts[tileY][tileX];

        for (var i = 0; i < histogramSize; i++) {
          cumulative += histogram[i];
          lut[i] = denominator <= 0
              ? i
              : (((cumulative - firstNonZero) * 255 / denominator)
                    .round()
                    .clamp(0, 255)
                    .toInt());
        }
      }
    }

    final output = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 3,
    );
    final tileWidth = source.width / tilesX;
    final tileHeight = source.height / tilesY;

    for (var y = 0; y < source.height; y++) {
      final gridY = y / tileHeight - 0.5;
      final rawY0 = gridY.floor();
      final fractionY = (gridY - rawY0).clamp(0.0, 1.0).toDouble();
      final y0 = rawY0.clamp(0, tilesY - 1).toInt();
      final y1 = (rawY0 + 1).clamp(0, tilesY - 1).toInt();

      for (var x = 0; x < source.width; x++) {
        final gridX = x / tileWidth - 0.5;
        final rawX0 = gridX.floor();
        final fractionX = (gridX - rawX0).clamp(0.0, 1.0).toDouble();
        final x0 = rawX0.clamp(0, tilesX - 1).toInt();
        final x1 = (rawX0 + 1).clamp(0, tilesX - 1).toInt();

        final pixel = source.getPixel(x, y);
        final red = pixel.r.toDouble();
        final green = pixel.g.toDouble();
        final blue = pixel.b.toDouble();
        final luminance =
            (0.299 * red + 0.587 * green + 0.114 * blue)
                .round()
                .clamp(0, 255)
                .toInt();

        final topLeft = tileLuts[y0][x0][luminance];
        final topRight = tileLuts[y0][x1][luminance];
        final bottomLeft = tileLuts[y1][x0][luminance];
        final bottomRight = tileLuts[y1][x1][luminance];

        final top =
            topLeft * (1 - fractionX) + topRight * fractionX;
        final bottom =
            bottomLeft * (1 - fractionX) + bottomRight * fractionX;
        final enhancedLuminance =
            (top * (1 - fractionY) + bottom * fractionY)
                .round()
                .clamp(0, 255)
                .toInt();

        final scale = luminance == 0 ? 0.0 : enhancedLuminance / luminance;
        output.setPixelRgb(
          x,
          y,
          (red * scale).round().clamp(0, 255),
          (green * scale).round().clamp(0, 255),
          (blue * scale).round().clamp(0, 255),
        );
      }
    }

    return output;
  }
}
