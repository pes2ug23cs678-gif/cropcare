// classifier.dart — ONNX inference + optional per-crop constraint (mirrors Python `LeafClassifier`).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:onnxruntime/onnxruntime.dart';
import '../config.dart';
import '../models/prediction.dart';

class LeafClassifier {
  OrtSession? _session;
  List<String> _classes = const [];

  List<String> get classes => _classes;

  /// Distinct crops present in classes.json, e.g. ['Cotton','Potato','Rice','Tomato'].
  List<String> crops() {
    final set = _classes.map((c) => c.split('___').first).toSet().toList()..sort();
    return set;
  }

  /// Load classes.json + the ONNX model once. Call before predict().
  Future<void> ensureLoaded() async {
    if (_session != null) return;
    OrtEnv.instance.init();
    final rawClasses = await rootBundle.loadString(Config.classesAsset);
    _classes = (json.decode(rawClasses) as List).cast<String>();
    final modelBytes =
        (await rootBundle.load(Config.modelAsset)).buffer.asUint8List();
    _session = OrtSession.fromBuffer(modelBytes, OrtSessionOptions());
  }

  /// Preprocess exactly like training: resize 224, /255, (x-mean)/std, CHW, batch 1.
  Float32List _preprocess(img.Image src) {
    final im = img.copyResize(src,
        width: Config.imgSize,
        height: Config.imgSize,
        interpolation: img.Interpolation.linear);
    const n = Config.imgSize * Config.imgSize;
    final out = Float32List(3 * n);
    // CHW layout: index = c*H*W + y*W + x
    for (int y = 0; y < Config.imgSize; y++) {
      for (int x = 0; x < Config.imgSize; x++) {
        final px = im.getPixel(x, y);
        final rgb = [px.r / 255.0, px.g / 255.0, px.b / 255.0];
        final p = y * Config.imgSize + x;
        for (int c = 0; c < 3; c++) {
          out[c * n + p] = (rgb[c] - Config.mean[c]) / Config.std[c];
        }
      }
    }
    return out;
  }

  List<double> _softmax(List<double> v) {
    final m = v.reduce((a, b) => a > b ? a : b);
    final exps = v.map((x) => math.exp(x - m)).toList();
    final sum = exps.reduce((a, b) => a + b);
    return exps.map((e) => e / sum).toList();
  }

  /// Run the model; optionally constrain to one crop and renormalise.
  Future<Prediction?> predict(img.Image src, String crop) async {
    await ensureLoaded();
    final input = _preprocess(src);
    final tensor = OrtValueTensor.createTensorWithDataList(
        input, [1, 3, Config.imgSize, Config.imgSize]);
    final runOptions = OrtRunOptions();
    final outputs =
        _session!.run(runOptions, {Config.inputName: tensor});
    // output shape [1, N] -> List<List<double>>
    final raw = outputs.first?.value;
    final logits = ((raw as List).first as List)
        .map((e) => (e as num).toDouble())
        .toList();
    tensor.release();
    runOptions.release();
    for (final o in outputs) {
      o?.release();
    }

    var probs = _softmax(logits);

    // crop constraint: keep only that crop's classes and renormalise
    if (crop.isNotEmpty && crop != 'auto') {
      final sel = <int>[];
      for (int i = 0; i < _classes.length; i++) {
        if (_classes[i].split('___').first.toLowerCase() == crop.toLowerCase()) {
          sel.add(i);
        }
      }
      final s = sel.fold<double>(0, (acc, i) => acc + probs[i]);
      if (sel.isNotEmpty && s > 0) {
        final masked = List<double>.filled(probs.length, 0);
        for (final i in sel) {
          masked[i] = probs[i] / s;
        }
        probs = masked;
      }
    }

    final idx = List<int>.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));
    final order = idx.where((i) => probs[i] > 0).toList();
    if (order.isEmpty) return null;

    final all = order.map((i) => LabelScore(_classes[i], probs[i])).toList();
    final top = all.take(3).toList();
    final bestP = top.first.prob;
    final margin = bestP - (top.length > 1 ? top[1].prob : 0.0);
    return Prediction(
      all: all,
      top: top,
      bestLabel: top.first.label,
      bestP: bestP,
      margin: margin,
    );
  }
}
