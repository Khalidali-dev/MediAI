import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/skin_analysis_model.dart';

class SkinTfliteDatasource {
  static const String modelAssetPath = 'assets/models/skin_model.tflite';
  static const String labelsAssetPath = 'assets/models/labels.txt';

  static const double varianceThreshold = 180.0;

  static const double edgeGradientThreshold = 5.0;

  Uint8List? _cachedModelBytes;
  List<String>? _cachedLabels;

  Future<Uint8List> getModelBytes() async {
    if (_cachedModelBytes != null) return _cachedModelBytes!;
    final byteData = await rootBundle.load(modelAssetPath);
    _cachedModelBytes = byteData.buffer.asUint8List();
    return _cachedModelBytes!;
  }

  Future<List<String>> getLabels() async {
    if (_cachedLabels != null) return _cachedLabels!;
    final rawText = await rootBundle.loadString(labelsAssetPath);
    _cachedLabels = rawText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return _cachedLabels!;
  }

  Future<SkinAnalysisModel> runInference({
    required String imagePath,
    required Uint8List modelBytes,
    required List<String> labels,
  }) async {
    final imageFile = File(imagePath);
    if (!await imageFile.exists()) {
      throw Exception('Lesion image not found at path: $imagePath');
    }

    final rawImageBytes = await imageFile.readAsBytes();

    final rawProbabilities = await Isolate.run(() {
      return _isolatedInferenceWorker(
        imageBytes: rawImageBytes,
        modelBytes: modelBytes,
        numClasses: labels.length,
      );
    });

    return SkinAnalysisModel.fromInference(
      probabilities: rawProbabilities,
      labels: labels,
      imagePath: imagePath,
    );
  }

  static ({double variance, double edgeGradient}) computeVarianceAndGradient(
    img.Image image,
  ) {
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = width * height;
    if (totalPixels == 0) {
      return (variance: 0.0, edgeGradient: 0.0);
    }

    final Float64List luminance = Float64List(totalPixels);
    double sumLuminance = 0.0;
    double sumSqLuminance = 0.0;

    int idx = 0;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        final double lum = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        luminance[idx++] = lum;
        sumLuminance += lum;
        sumSqLuminance += lum * lum;
      }
    }

    final double mean = sumLuminance / totalPixels;
    final double variance = (sumSqLuminance / totalPixels) - (mean * mean);

    double totalGradient = 0.0;
    int gradientPixels = 0;

    for (int y = 1; y < height - 1; y++) {
      final int rowAbove = (y - 1) * width;
      final int rowCurrent = y * width;
      final int rowBelow = (y + 1) * width;

      for (int x = 1; x < width - 1; x++) {
        final double gx =
            -luminance[rowAbove + (x - 1)] +
            luminance[rowAbove + (x + 1)] -
            2.0 * luminance[rowCurrent + (x - 1)] +
            2.0 * luminance[rowCurrent + (x + 1)] -
            luminance[rowBelow + (x - 1)] +
            luminance[rowBelow + (x + 1)];

        final double gy =
            -luminance[rowAbove + (x - 1)] -
            2.0 * luminance[rowAbove + x] -
            luminance[rowAbove + (x + 1)] +
            luminance[rowBelow + (x - 1)] +
            2.0 * luminance[rowBelow + x] +
            luminance[rowBelow + (x + 1)];

        totalGradient += math.sqrt(gx * gx + gy * gy);
        gradientPixels++;
      }
    }

    final double meanGradient = gradientPixels > 0
        ? totalGradient / gradientPixels
        : 0.0;

    return (variance: variance, edgeGradient: meanGradient);
  }

  static const double luminanceStdDevThreshold = 18.0;

  static const double minSkinPixelRatio = 0.50;

  static const double centerStdDevThreshold = 20.0;

  static double computeSkinPixelRatio(img.Image image, {int patchSize = 100}) {
    final int startX = (image.width - patchSize) ~/ 2;
    final int startY = (image.height - patchSize) ~/ 2;
    final int endX = startX + patchSize;
    final int endY = startY + patchSize;
    final int totalPixels = patchSize * patchSize;
    if (totalPixels <= 0) return 0.0;

    int skinPixelCount = 0;

    for (int y = startY; y < endY; y++) {
      for (int x = startX; x < endX; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r.toDouble();
        final double g = pixel.g.toDouble();
        final double b = pixel.b.toDouble();

        final double cb = -0.1687 * r - 0.3313 * g + 0.5 * b + 128.0;
        final double cr = 0.5 * r - 0.4187 * g - 0.0813 * b + 128.0;

        if (cb >= 77.0 && cb <= 127.0 && cr >= 133.0 && cr <= 173.0) {
          skinPixelCount++;
        }
      }
    }

    return skinPixelCount / totalPixels;
  }

  static double computeCenterRoiLuminanceStdDev(
    img.Image image, {
    int roiSize = 80,
  }) {
    final int startX = (image.width - roiSize) ~/ 2;
    final int startY = (image.height - roiSize) ~/ 2;
    final int endX = startX + roiSize;
    final int endY = startY + roiSize;
    final int totalPixels = roiSize * roiSize;
    if (totalPixels <= 0) return 0.0;

    double sumLuminance = 0.0;
    double sumSqLuminance = 0.0;

    for (int y = startY; y < endY; y++) {
      for (int x = startX; x < endX; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r.toDouble();
        final double g = pixel.g.toDouble();
        final double b = pixel.b.toDouble();
        final double lum = 0.299 * r + 0.587 * g + 0.114 * b;

        sumLuminance += lum;
        sumSqLuminance += lum * lum;
      }
    }

    final double mean = sumLuminance / totalPixels;
    final double variance = (sumSqLuminance / totalPixels) - (mean * mean);
    return math.sqrt(math.max(0.0, variance));
  }

  static ({
    double meanLuminance,
    double stdDevLuminance,
    double stdDevRed,
    double stdDevBlue,
  })
  computeLuminanceAndColorStats(img.Image image) {
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = width * height;
    if (totalPixels == 0) {
      return (
        meanLuminance: 0.0,
        stdDevLuminance: 0.0,
        stdDevRed: 0.0,
        stdDevBlue: 0.0,
      );
    }

    double sumLuminance = 0.0;
    double sumSqLuminance = 0.0;
    double sumRed = 0.0;
    double sumSqRed = 0.0;
    double sumBlue = 0.0;
    double sumSqBlue = 0.0;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r.toDouble();
        final double g = pixel.g.toDouble();
        final double b = pixel.b.toDouble();
        final double lum = 0.299 * r + 0.587 * g + 0.114 * b;

        sumLuminance += lum;
        sumSqLuminance += lum * lum;
        sumRed += r;
        sumSqRed += r * r;
        sumBlue += b;
        sumSqBlue += b * b;
      }
    }

    final double meanLuminance = sumLuminance / totalPixels;
    final double varLuminance =
        (sumSqLuminance / totalPixels) - (meanLuminance * meanLuminance);
    final double stdDevLuminance = math.sqrt(math.max(0.0, varLuminance));

    final double meanRed = sumRed / totalPixels;
    final double varRed = (sumSqRed / totalPixels) - (meanRed * meanRed);
    final double stdDevRed = math.sqrt(math.max(0.0, varRed));

    final double meanBlue = sumBlue / totalPixels;
    final double varBlue = (sumSqBlue / totalPixels) - (meanBlue * meanBlue);
    final double stdDevBlue = math.sqrt(math.max(0.0, varBlue));

    return (
      meanLuminance: meanLuminance,
      stdDevLuminance: stdDevLuminance,
      stdDevRed: stdDevRed,
      stdDevBlue: stdDevBlue,
    );
  }

  static const double frameSkinRatioThreshold = 0.45;

  static double computeFrameSkinPixelRatio(img.Image image) {
    final int totalPixels = image.width * image.height;
    if (totalPixels <= 0) return 0.0;

    int skinPixelCount = 0;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r.toDouble();
        final double g = pixel.g.toDouble();
        final double b = pixel.b.toDouble();

        final double cb = -0.1687 * r - 0.3313 * g + 0.5 * b + 128.0;
        final double cr = 0.5 * r - 0.4187 * g - 0.0813 * b + 128.0;

        if (cb >= 77.0 && cb <= 127.0 && cr >= 133.0 && cr <= 173.0) {
          skinPixelCount++;
        }
      }
    }

    return skinPixelCount / totalPixels;
  }

  static ({double h, double s, double v}) rgbToHsv(
    double r,
    double g,
    double b,
  ) {
    final double maxVal = math.max(r, math.max(g, b));
    final double minVal = math.min(r, math.min(g, b));
    final double delta = maxVal - minVal;

    double h = 0.0;
    if (delta > 0.00001) {
      if (maxVal == r) {
        h = 60.0 * (((g - b) / delta) % 6.0);
      } else if (maxVal == g) {
        h = 60.0 * (((b - r) / delta) + 2.0);
      } else {
        h = 60.0 * (((r - g) / delta) + 4.0);
      }
      if (h < 0.0) h += 360.0;
    }

    final double s = maxVal > 0.00001 ? delta / maxVal : 0.0;
    final double v = maxVal;

    return (h: h, s: s, v: v);
  }

  static ({bool isValid, double skinRatio, int saturatedNonBioCount})
  checkHsvColorGates(img.Image image) {
    final int width = image.width;
    final int height = image.height;
    final int totalPixels = width * height;
    if (totalPixels == 0) {
      return (isValid: false, skinRatio: 0.0, saturatedNonBioCount: 0);
    }

    int skinPixelCount = 0;
    int saturatedNonBioCount = 0;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final pixel = image.getPixel(x, y);
        final double r = pixel.r / 255.0;
        final double g = pixel.g / 255.0;
        final double b = pixel.b / 255.0;

        final hsv = rgbToHsv(r, g, b);
        final double h = hsv.h;
        final double s = hsv.s;
        final double v = hsv.v;

        final bool isBlueLed =
            (h >= 180.0 && h <= 260.0) && (s > 0.45 && v > 0.35);
        final bool isNeonOrArtificialHue =
            (h >= 55.0 && h <= 315.0) && s > 0.45;
        final bool isOverlySaturated =
            (s > 0.85 && !(h <= 50.0 || h >= 320.0)) || s > 0.95;

        if (isBlueLed || isNeonOrArtificialHue || isOverlySaturated) {
          saturatedNonBioCount++;
        }

        final bool isBiologicalSkinH =
            (h >= 0.0 && h <= 50.0) || (h >= 320.0 && h <= 360.0);
        final bool isBiologicalSkinS = s >= 0.05 && s <= 0.85;
        final bool isBiologicalSkinV = v >= 0.20 && v <= 1.0;

        if (isBiologicalSkinH && isBiologicalSkinS && isBiologicalSkinV) {
          skinPixelCount++;
        }
      }
    }

    if (saturatedNonBioCount > 50) {
      return (
        isValid: false,
        skinRatio: skinPixelCount / totalPixels,
        saturatedNonBioCount: saturatedNonBioCount,
      );
    }

    final double skinRatio = skinPixelCount / totalPixels;
    final bool isValid = skinRatio >= 0.20;

    return (
      isValid: isValid,
      skinRatio: skinRatio,
      saturatedNonBioCount: saturatedNonBioCount,
    );
  }

  static bool hasGeometricStructure(
    img.Image image, {
    double edgeThreshold = 40.0,
    int minSpan = 90,
  }) {
    final int width = image.width;
    final int height = image.height;
    if (width < minSpan || height < minSpan) return false;

    final Float64List luma = Float64List(width * height);
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final p = image.getPixel(x, y);
        luma[y * width + x] = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      }
    }

    final Uint8List isHighEdge = Uint8List(width * height);
    for (int y = 1; y < height - 1; y++) {
      final int rowAbove = (y - 1) * width;
      final int rowCurrent = y * width;
      final int rowBelow = (y + 1) * width;

      for (int x = 1; x < width - 1; x++) {
        final double gx =
            -luma[rowAbove + (x - 1)] +
            luma[rowAbove + (x + 1)] -
            2.0 * luma[rowCurrent + (x - 1)] +
            2.0 * luma[rowCurrent + (x + 1)] -
            luma[rowBelow + (x - 1)] +
            luma[rowBelow + (x + 1)];

        final double gy =
            -luma[rowAbove + (x - 1)] -
            2.0 * luma[rowAbove + x] -
            luma[rowAbove + (x + 1)] +
            luma[rowBelow + (x - 1)] +
            2.0 * luma[rowBelow + x] +
            luma[rowBelow + (x + 1)];

        final double mag = math.sqrt(gx * gx + gy * gy);
        if (mag >= edgeThreshold) {
          isHighEdge[rowCurrent + x] = 1;
        }
      }
    }

    for (int y = 1; y < height - 1; y++) {
      int run = 0;
      for (int x = 1; x < width - 1; x++) {
        if (isHighEdge[y * width + x] == 1 ||
            isHighEdge[(y - 1) * width + x] == 1 ||
            isHighEdge[(y + 1) * width + x] == 1) {
          run++;
          if (run >= minSpan) return true;
        } else {
          run = 0;
        }
      }
    }

    for (int x = 1; x < width - 1; x++) {
      int run = 0;
      for (int y = 1; y < height - 1; y++) {
        if (isHighEdge[y * width + x] == 1 ||
            isHighEdge[y * width + (x - 1)] == 1 ||
            isHighEdge[y * width + (x + 1)] == 1) {
          run++;
          if (run >= minSpan) return true;
        } else {
          run = 0;
        }
      }
    }

    for (int d = -(width - minSpan); d <= (height - minSpan); d++) {
      int run = 0;
      for (int x = 1; x < width - 1; x++) {
        final int y = x + d;
        if (y >= 1 && y < height - 1) {
          if (isHighEdge[y * width + x] == 1 ||
              isHighEdge[(y - 1) * width + x] == 1 ||
              isHighEdge[(y + 1) * width + x] == 1) {
            run++;
            if (run >= minSpan) return true;
          } else {
            run = 0;
          }
        }
      }
    }

    for (int s = minSpan; s <= (width + height - minSpan); s++) {
      int run = 0;
      for (int x = 1; x < width - 1; x++) {
        final int y = s - x;
        if (y >= 1 && y < height - 1) {
          if (isHighEdge[y * width + x] == 1 ||
              isHighEdge[(y - 1) * width + x] == 1 ||
              isHighEdge[(y + 1) * width + x] == 1) {
            run++;
            if (run >= minSpan) return true;
          } else {
            run = 0;
          }
        }
      }
    }

    return false;
  }

  static bool hasCentralErythemaOrLesionNucleus(img.Image image) {
    const int roiSize = 100;
    final int startX = (image.width - roiSize) ~/ 2;
    final int startY = (image.height - roiSize) ~/ 2;
    const int totalPixels = roiSize * roiSize;

    int inflamedCount = 0;
    double sumLum = 0.0;
    double sumSqLum = 0.0;

    for (int y = 0; y < roiSize; y++) {
      for (int x = 0; x < roiSize; x++) {
        final p = image.getPixel(startX + x, startY + y);
        final int r = p.r.toInt();
        final int g = p.g.toInt();
        final int b = p.b.toInt();

        if (r > g + 15 && r > b + 15) {
          final hsv = rgbToHsv(r / 255.0, g / 255.0, b / 255.0);
          final bool isErythemaHue =
              (hsv.h >= 0.0 && hsv.h <= 22.0) ||
              (hsv.h >= 320.0 && hsv.h <= 360.0);
          if (isErythemaHue && hsv.s >= 0.08) {
            inflamedCount++;
          }
        }

        final double lum = 0.299 * r + 0.587 * g + 0.114 * b;
        sumLum += lum;
        sumSqLum += lum * lum;
      }
    }

    final double meanLum = sumLum / totalPixels;
    final double varLum = (sumSqLum / totalPixels) - (meanLum * meanLum);
    final double stdDev = math.sqrt(math.max(0.0, varLum));

    return inflamedCount >= 300 && stdDev >= 4.0;
  }

  static List<double> runIsolatedInferenceWorkerForTest({
    required Uint8List imageBytes,
    required Uint8List modelBytes,
    required int numClasses,
  }) {
    return _isolatedInferenceWorker(
      imageBytes: imageBytes,
      modelBytes: modelBytes,
      numClasses: numClasses,
    );
  }

  static List<double> _isolatedInferenceWorker({
    required Uint8List imageBytes,
    required Uint8List modelBytes,
    required int numClasses,
  }) {
    final decodedImage = img.decodeImage(imageBytes);
    if (decodedImage == null) {
      throw Exception('Failed to decode image format.');
    }

    final resized = img.copyResize(decodedImage, width: 224, height: 224);

    final bool isErythemaBypass = hasCentralErythemaOrLesionNucleus(resized);

    if (!isErythemaBypass) {
      if (hasGeometricStructure(resized, edgeThreshold: 40.0, minSpan: 90)) {
        return List.filled(numClasses, -1.0);
      }

      final hsvCheck = checkHsvColorGates(resized);
      if (!hsvCheck.isValid) {
        return List.filled(numClasses, -1.0);
      }
    }

    const int sampleSize = 120;
    const int startX = (224 - sampleSize) ~/ 2;
    const int startY = (224 - sampleSize) ~/ 2;
    const int totalSampledPixels = sampleSize * sampleSize;

    double sumLum = 0.0;
    double sumSqLum = 0.0;

    for (int y = 0; y < sampleSize; y++) {
      for (int x = 0; x < sampleSize; x++) {
        final p = resized.getPixel(startX + x, startY + y);
        final double lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        sumLum += lum;
        sumSqLum += lum * lum;
      }
    }

    final double meanLum = sumLum / totalSampledPixels;
    final double varLum = (sumSqLum / totalSampledPixels) - (meanLum * meanLum);
    final double stdDev = math.sqrt(math.max(0.0, varLum));

    if (stdDev < 14.0 && !isErythemaBypass) {
      return List.filled(numClasses, 0.0);
    }

    final inputTensor = List.generate(
      1,
      (_) => List.generate(
        224,
        (y) => List.generate(224, (x) {
          final pixel = resized.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    );

    final interpreter = Interpreter.fromBuffer(modelBytes);
    try {
      final outputTensors = interpreter.getOutputTensors();
      final outputShape = outputTensors.isNotEmpty
          ? outputTensors[0].shape
          : [1, numClasses];
      final int batchSize = outputShape.isNotEmpty ? outputShape[0] : 1;
      final int outputSize = outputShape.length > 1
          ? outputShape[1]
          : numClasses;

      final outputTensor = List.generate(
        batchSize,
        (_) => List.filled(outputSize, 0.0),
      );
      interpreter.run(inputTensor, outputTensor);
      return List<double>.from(outputTensor[0]);
    } finally {
      interpreter.close();
    }
  }
}
