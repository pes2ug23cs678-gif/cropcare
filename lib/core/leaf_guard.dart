// leaf_guard.dart — reject photos that aren't a leaf, before the model runs.
// Mirrors the Python `LeafGuard`: two HSV colour signals separate a leaf from
// soil / bird / document / skin.
import 'package:image/image.dart' as img;
import '../config.dart';

class LeafSignals {
  final double broad; // green+yellow+olive band (leaves AND yellowed leaves; tan soil leaks in)
  final double green; // tight true-green band (soil/skin/grey birds score ~0)
  const LeafSignals(this.broad, this.green);
}

class LeafGuard {
  // Thresholds below are the Python PIL-HSV cut-offs (H,S,V on 0..255) converted
  // to standard HSV (H in degrees 0..360, S/V in 0..1), so behaviour matches:
  //   broad: H 28..100, S>=45, V>=30   ->  H 39.5..141.2 deg, S>=0.176, V>=0.118
  //   green: H 55..100, S>=50, V>=30   ->  H 77.6..141.2 deg, S>=0.196, V>=0.118
  static const double _broadHLo = 39.53, _broadHHi = 141.18;
  static const double _greenHLo = 77.65, _greenHHi = 141.18;
  static const double _broadSMin = 0.1765, _greenSMin = 0.1961, _vMin = 0.1176;

  /// Fractions of foliage-like pixels on a small 128px copy (cheap; ratio is scale-free).
  LeafSignals signals(img.Image src) {
    final im = img.copyResize(src, width: 128, height: 128,
        interpolation: img.Interpolation.average);
    int broadCount = 0, greenCount = 0, total = 0;
    for (final p in im) {
      final hsv = _rgbToHsv(p.r / 255.0, p.g / 255.0, p.b / 255.0);
      final h = hsv[0], s = hsv[1], v = hsv[2];
      if (h >= _broadHLo && h <= _broadHHi && s >= _broadSMin && v >= _vMin) {
        broadCount++;
      }
      if (h >= _greenHLo && h <= _greenHHi && s >= _greenSMin && v >= _vMin) {
        greenCount++;
      }
      total++;
    }
    if (total == 0) return const LeafSignals(0, 0);
    return LeafSignals(broadCount / total, greenCount / total);
  }

  bool isLeaf(LeafSignals s) =>
      s.green >= Config.greenMin || s.broad >= Config.broadMin;

  // Standard RGB(0..1) -> HSV: H in degrees (0..360), S and V in 0..1.
  List<double> _rgbToHsv(double r, double g, double b) {
    final maxc = [r, g, b].reduce((a, c) => a > c ? a : c);
    final minc = [r, g, b].reduce((a, c) => a < c ? a : c);
    final v = maxc;
    final delta = maxc - minc;
    final s = maxc == 0 ? 0.0 : delta / maxc;
    double h;
    if (delta == 0) {
      h = 0;
    } else if (maxc == r) {
      h = 60 * (((g - b) / delta) % 6);
    } else if (maxc == g) {
      h = 60 * (((b - r) / delta) + 2);
    } else {
      h = 60 * (((r - g) / delta) + 4);
    }
    if (h < 0) h += 360;
    return [h, s, v];
  }
}
