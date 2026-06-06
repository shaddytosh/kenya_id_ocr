import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/painting.dart' show Size;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'kenya_id_parser.dart';
import 'kenya_id_result.dart';

/// Reads a Kenyan ID from an image file or path.
///
/// ```dart
/// final reader = KenyaIdReader();
/// final result = await reader.readFromFile(File(imagePath));
/// await reader.dispose();
/// ```
class KenyaIdReader {
  final TextRecognizer _recognizer;
  final KenyaIdParser _parser;

  KenyaIdReader()
      : _recognizer = TextRecognizer(script: TextRecognitionScript.latin),
        _parser = KenyaIdParser();

  /// Extract ID data from a [File].
  Future<KenyaIdResult> readFromFile(File file) async {
    final inputImage = InputImage.fromFile(file);
    return _process(inputImage);
  }

  /// Extract ID data from a file path string.
  Future<KenyaIdResult> readFromPath(String path) async {
    final inputImage = InputImage.fromFilePath(path);
    return _process(inputImage);
  }

  /// Extract ID data from raw image bytes.
  /// [width] and [height] are the image dimensions in pixels.
  Future<KenyaIdResult> readFromBytes(
      Uint8List bytes, {
        required int width,
        required int height,
        InputImageRotation rotation = InputImageRotation.rotation0deg,
        InputImageFormat format = InputImageFormat.nv21,
      }) async {
    final metadata = InputImageMetadata(
      size: Size(width.toDouble(), height.toDouble()),
      rotation: rotation,
      format: format,
      bytesPerRow: width,
    );
    final inputImage = InputImage.fromBytes(bytes: bytes, metadata: metadata);
    return _process(inputImage);
  }

  Future<KenyaIdResult> _process(InputImage inputImage) async {
    final recognized = await _recognizer.processImage(inputImage);
    final rawText = recognized.text;
    return _parser.parse(rawText);
  }

  /// Release ML Kit resources. Call when done.
  Future<void> dispose() => _recognizer.close();
}