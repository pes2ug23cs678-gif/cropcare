// config.dart — every tunable in one place (mirrors the Python `Config` dataclass).
import 'package:flutter/material.dart';

class Config {
  // asset paths (bundled inside the app)
  static const String modelAsset = 'assets/model.onnx';
  static const String classesAsset = 'assets/classes.json';
  static const String remediesAsset = 'assets/remedies.json';

  // must match the exported model (b0/mobilenet = 224, b3 = 300)
  static const int imgSize = 224;

  // confidence gate
  static const double defaultThreshold = 0.60; // below this -> ask an expert
  static const double marginMin = 0.10; // top1 must beat top2 by this

  // leaf-validity guard (fractions of pixels)
  static const double greenMin = 0.05; // accept if this fraction is truly GREEN, OR
  static const double broadMin = 0.65; // foliage-hue fills most of the frame

  // ImageNet normalisation (same as training)
  static const List<double> mean = [0.485, 0.456, 0.406];
  static const List<double> std = [0.229, 0.224, 0.225];

  // ONNX graph I/O names (set during export)
  static const String inputName = 'input';

  // severity -> accent colour (same hex as the web app)
  static const Map<String, Color> severityColor = {
    'None': Color(0xFF157347),
    'Low': Color(0xFF5A9E3A),
    'Moderate': Color(0xFFB4690E),
    'High': Color(0xFFD4541F),
    'Critical': Color(0xFFC0271A),
    'Pest': Color(0xFFB4690E),
  };

  // language dropdown: (display label, code)
  static const List<MapEntry<String, String>> langs = [
    MapEntry('English', 'en'),
    MapEntry('हिन्दी (Hindi)', 'hi'),
    MapEntry('मराठी (Marathi)', 'mr'),
    MapEntry('తెలుగు (Telugu)', 'te'),
    MapEntry('தமிழ் (Tamil)', 'ta'),
    MapEntry('ಕನ್ನಡ (Kannada)', 'kn'),
    MapEntry('বাংলা (Bengali)', 'bn'),
    MapEntry('ਪੰਜਾਬੀ (Punjabi)', 'pa'),
    MapEntry('ગુજરાતી (Gujarati)', 'gu'),
  ];
}
