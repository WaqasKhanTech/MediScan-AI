import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_result.dart';
import 'ocr_service.dart';

class MlKitOcrService implements OcrService {
  @override
  Future<OcrResult> recognizeText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    final stopwatch = Stopwatch()..start();

    try {
      final recognizedText = await recognizer.processImage(inputImage);

      stopwatch.stop();

      final lines = <String>[];

      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          lines.add(line.text);
        }
      }

      return OcrResult(
        rawText: recognizedText.text,
        lines: lines,
        imagePath: imagePath,
        processingTimeMs: stopwatch.elapsedMilliseconds,
      );
    } finally {
      await recognizer.close();
    }
  }
}
