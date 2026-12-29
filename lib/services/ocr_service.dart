import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR using Google ML Kit's bundled Latin text recogniser.
/// No internet connection is required and images never leave the device.
class OcrService {
  const OcrService();

  /// Returns all recognised text from the image at [imagePath].
  Future<String> recognizeText(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      return recognized.text;
    } finally {
      await recognizer.close();
    }
  }
}
