// prediction.dart — typed hand-off between classifier and gate (mirrors Python `Prediction`).

class LabelScore {
  final String label;
  final double prob;
  const LabelScore(this.label, this.prob);
}

class Prediction {
  final List<LabelScore> all; // every class with prob > 0, high -> low
  final List<LabelScore> top; // top 3
  final String bestLabel;
  final double bestP;
  final double margin; // bestP - secondP

  const Prediction({
    required this.all,
    required this.top,
    required this.bestLabel,
    required this.bestP,
    required this.margin,
  });
}
