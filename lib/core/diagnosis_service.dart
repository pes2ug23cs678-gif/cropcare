// diagnosis_service.dart — orchestrator; wires the whole pipeline (mirrors Python `CropCareApp.diagnose`).
import 'package:image/image.dart' as img;
import '../data/remedy_book.dart';
import '../models/prediction.dart';
import 'classifier.dart';
import 'confidence_gate.dart';
import 'leaf_guard.dart';

enum DiagnosisKind { notLeaf, lowConfidence, remedy }

class DiagnosisResult {
  final DiagnosisKind kind;
  final List<LabelScore> scores; // top-3 for the bar chart (empty for notLeaf)
  final List<LabelScore> top; // closest guesses (lowConfidence / remedy)
  final String? label; // chosen disease (remedy only)
  final double confidence; // bestP (remedy / lowConfidence)
  final LeafSignals? signals; // for the not-leaf card

  const DiagnosisResult({
    required this.kind,
    this.scores = const [],
    this.top = const [],
    this.label,
    this.confidence = 0,
    this.signals,
  });
}

class DiagnosisService {
  final RemedyBook book;
  final LeafGuard guard;
  final LeafClassifier classifier;
  final ConfidenceGate gate;

  DiagnosisService({
    required this.book,
    required this.guard,
    required this.classifier,
    required this.gate,
  });

  List<String> crops() => classifier.crops();

  /// The full decision pipeline, readable top-to-bottom.
  Future<DiagnosisResult> diagnose(
      img.Image image, double threshold, String crop) async {
    // 1) leaf-validity guard — junk never reaches the model
    final sig = guard.signals(image);
    if (!guard.isLeaf(sig)) {
      return DiagnosisResult(kind: DiagnosisKind.notLeaf, signals: sig);
    }

    // 2) classify (optionally constrained to a chosen crop)
    final pred = await classifier.predict(image, crop);
    if (pred == null) {
      return const DiagnosisResult(kind: DiagnosisKind.notLeaf);
    }

    // 3) confidence gate -> 4) which card
    if (!gate.isConfident(pred.bestP, pred.margin, threshold)) {
      return DiagnosisResult(
        kind: DiagnosisKind.lowConfidence,
        scores: pred.top,
        top: pred.top,
        confidence: pred.bestP,
      );
    }
    return DiagnosisResult(
      kind: DiagnosisKind.remedy,
      scores: pred.top,
      top: pred.top,
      label: pred.bestLabel,
      confidence: pred.bestP,
    );
  }
}
