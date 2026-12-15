import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// How the model expects pixel values. If predictions look random,
/// try the other two options (this is the most common thing to get wrong).
enum InputScale { zeroToOne, zeroTo255, minusOneToOne }

const InputScale kInputScale = InputScale.zeroToOne;

class Prediction {
  final String rawLabel;
  final double confidence;

  Prediction(this.rawLabel, this.confidence);

  String get crop => _clean(rawLabel.split('___').first);

  String get condition {
    final parts = rawLabel.split('___');
    return parts.length > 1 ? _clean(parts[1]) : '';
  }

  bool get isHealthy => condition.toLowerCase() == 'healthy';

  static String _clean(String s) => s
      .replaceAll('_', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class PlantClassifier {
  late final Interpreter _interpreter;
  late final List<String> _labels;
  late final int _inputH;
  late final int _inputW;
  late final int _numClasses;

  /// Set when labels.txt doesn't match the model output size.
  String? labelWarning;

  Future<void> load() async {
    _interpreter = await Interpreter.fromAsset('assets/model.tflite');

    final raw = await rootBundle.loadString('assets/labels.txt');
    _labels = raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final inShape = _interpreter.getInputTensor(0).shape; // [1, H, W, 3]
    _inputH = inShape[1];
    _inputW = inShape[2];
    _numClasses = _interpreter.getOutputTensor(0).shape.last;

    if (_labels.length != _numClasses) {
      labelWarning = 'labels.txt has ${_labels.length} labels but the model '
          'outputs $_numClasses classes. Names may be wrong.';
    }
  }

  double _scale(num v) {
    switch (kInputScale) {
      case InputScale.zeroToOne:
        return v / 255.0;
      case InputScale.zeroTo255:
        return v.toDouble();
      case InputScale.minusOneToOne:
        return (v / 127.5) - 1.0;
    }
  }

  Future<List<Prediction>> classify(File file, {int topK = 3}) async {
    final decoded = img.decodeImage(await file.readAsBytes());
    if (decoded == null) throw Exception('Unsupported image file');

    final fixed = img.bakeOrientation(decoded);
    final resized = img.copyResize(fixed, width: _inputW, height: _inputH);

    final input = [
      List.generate(
        _inputH,
        (y) => List.generate(_inputW, (x) {
          final p = resized.getPixel(x, y);
          return [_scale(p.r), _scale(p.g), _scale(p.b)];
        }),
      ),
    ];

    final output = [List<double>.filled(_numClasses, 0.0)];
    _interpreter.run(input, output);

    var scores = output[0];
    final sum = scores.fold<double>(0, (a, b) => a + b);
    final looksLikeProbs = scores.every((s) => s >= 0) && (sum - 1.0).abs() < 0.02;
    if (!looksLikeProbs) scores = _softmax(scores);

    final order = List<int>.generate(scores.length, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));

    return order.take(topK).map((i) {
      final name = i < _labels.length ? _labels[i] : 'Class $i';
      return Prediction(name, scores[i]);
    }).toList();
  }

  List<double> _softmax(List<double> logits) {
    final maxV = logits.reduce(math.max);
    final exps = logits.map((l) => math.exp(l - maxV)).toList();
    final total = exps.fold<double>(0, (a, b) => a + b);
    return exps.map((e) => e / total).toList();
  }

  void close() => _interpreter.close();
}
