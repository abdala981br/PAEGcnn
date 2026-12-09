import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../core/constants.dart';

class YoloService {
  Interpreter? _interpreter;
  final int inputSize = 640;
  final double confidenceThreshold = 0.5;

  bool get isLoaded => _interpreter != null;

  Future<void> initializeModel() async {
    if (_interpreter != null) return;
    try {
      _interpreter = await Interpreter.fromAsset('assets/yolo11n_int8.tflite');
      _interpreter!.allocateTensors();
      debugPrint('Modelo TFLite carregado com sucesso.');
    } catch (e) {
      debugPrint('Erro ao carregar o modelo: $e');
      _interpreter = null;
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> runInferenceFromBytes(
    Uint8List imageBytes,
  ) async {
    if (_interpreter == null) return [];

    final img.Image? oriImage = img.decodeImage(imageBytes);
    if (oriImage == null) return [];

    return _executeYoloInference(oriImage);
  }

  Future<List<Map<String, dynamic>>> runInference(File imageFile) async {
    if (_interpreter == null) return [];

    final Uint8List imageBytes = await imageFile.readAsBytes();
    final img.Image? oriImage = img.decodeImage(imageBytes);
    if (oriImage == null) return [];

    return _executeYoloInference(oriImage);
  }

  // Lógica para processar a imagem e rodar o modelo
  List<Map<String, dynamic>> _executeYoloInference(img.Image oriImage) {
    final interpreter = _interpreter;
    if (interpreter == null) return [];

    // Redimensiona para o padrão do YOLO
    final img.Image resizedImage =
        img.copyResize(oriImage, width: inputSize, height: inputSize);

    // Prepara o tensor de entrada normalizado entre 0.0 e 1.0
    final input = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(
          inputSize,
          (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [
              pixel.r / 255.0,
              pixel.g / 255.0,
              pixel.b / 255.0,
            ];
          },
        ),
      ),
    );

    // Prepara o array de saída esperado pelo YOLO
    final output = List.generate(
      1,
      (_) => List.generate(84, (_) => List.filled(8400, 0.0)),
    );

    interpreter.run(input, output);

    final List<Map<String, dynamic>> detections = [];
    final List<List<double>> outputData = output[0];

    // Verifica as caixas de ancoragem da saída do YOLO
    for (int i = 0; i < 8400; i++) {
      double maxClassScore = 0.0;
      int classId = -1;

      // Verifica as classes do dataset para encontrar a maior confiança
      for (int c = 0; c < 80; c++) {
        final double score = outputData[4 + c][i];
        if (score > maxClassScore) {
          maxClassScore = score;
          classId = c;
        }
      }

      // Se a confiança passar do threshold, processa a posição do obstáculo
      if (maxClassScore > confidenceThreshold && classId >= 0) {
        final double xc = outputData[0][i];
        final double relativeCenterX = xc / inputSize;

        String posicao = 'no centro';
        if (relativeCenterX < 0.35) {
          posicao = 'à esquerda';
        } else if (relativeCenterX > 0.65) {
          posicao = 'à direita';
        }

        detections.add({
          'objeto': cocoClasses[classId],
          'posicao': posicao,
          'confianca': maxClassScore,
        });
      }
    }

    // Filtra duplicatas, mantendo apenas o objeto repetido com maior confiança
    final Map<String, Map<String, dynamic>> uniqueDetections = {};
    for (final det in detections) {
      final String key = '${det['objeto']}_${det['posicao']}';
      final current = uniqueDetections[key];
      if (current == null ||
          (det['confianca'] as double) > (current['confianca'] as double)) {
        uniqueDetections[key] = det;
      }
    }

    return uniqueDetections.values.toList();
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
