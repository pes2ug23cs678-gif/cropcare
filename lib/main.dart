// main.dart — app entry; builds the pipeline once and shows the home page.
import 'package:flutter/material.dart';

import 'core/classifier.dart';
import 'core/confidence_gate.dart';
import 'core/diagnosis_service.dart';
import 'core/leaf_guard.dart';
import 'data/remedy_book.dart';
import 'ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CropCareApp());
}

class CropCareApp extends StatelessWidget {
  const CropCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CropCare — Crop Leaf Doctor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2E7D32),
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF2E7D32),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const _Bootstrap(),
    );
  }
}

/// Loads remedies.json + model once, then shows the home page (or an error).
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<DiagnosisService> _future = _build();

  Future<DiagnosisService> _build() async {
    final book = await RemedyBook.load();
    final classifier = LeafClassifier();
    await classifier.ensureLoaded(); // load classes + ONNX up front
    return DiagnosisService(
      book: book,
      guard: LeafGuard(),
      classifier: classifier,
      gate: ConfidenceGate(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DiagnosisService>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Failed to load the model or data:\n\n${snap.error}\n\n'
                  'Make sure assets/model.onnx, assets/classes.json and '
                  'assets/remedies.json are present and listed in pubspec.yaml.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return HomePage(service: snap.data!);
      },
    );
  }
}
