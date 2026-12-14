// confidence_gate.dart — diagnose vs. "ask an expert" (mirrors Python `ConfidenceGate`).
import '../config.dart';

class ConfidenceGate {
  /// Confident only if the top prob clears the threshold AND beats #2 by the margin.
  bool isConfident(double bestP, double margin, double threshold) =>
      bestP >= threshold && margin >= Config.marginMin;
}
