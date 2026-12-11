import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

class ChessModelRuntime {
  static final OnnxRuntime _runtime = OnnxRuntime();
  static final Map<String, OrtSession> _sessions = {};

  Future<List<double>> run(
    String assetPath,
    List<double> input,
    List<int> shape,
  ) async {
    final session = await _sessionFor(assetPath);
    final inputTensor = await OrtValue.fromList(
      Float32List.fromList(input),
      shape,
    );
    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({session.inputNames.first: inputTensor});
      final output = outputs[session.outputNames.first];
      if (output == null) {
        throw StateError('Model tidak menghasilkan output.');
      }
      final values = await output.asFlattenedList();
      return values.map((value) => (value as num).toDouble()).toList();
    } finally {
      await inputTensor.dispose();
      if (outputs != null) {
        for (final value in outputs.values) {
          await value.dispose();
        }
      }
    }
  }

  Future<OrtSession> _sessionFor(String assetPath) async {
    final cached = _sessions[assetPath];
    if (cached != null) return cached;

    final session = await _runtime.createSessionFromAsset(assetPath);
    if (session.inputNames.length != 1 || session.outputNames.isEmpty) {
      await session.close();
      throw StateError(
        'Model harus memiliki satu input dan minimal satu output.',
      );
    }
    _sessions[assetPath] = session;
    return session;
  }
}
