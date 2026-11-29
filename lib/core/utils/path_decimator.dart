import 'dart:ui';

/// High-performance screen-space path decimator for route previews and mini-maps.
///
/// Prevents the raster thread from stroking tens of thousands of sub-pixel GPS
/// breadcrumbs on small thumbnails (such as 64dp [HistoryRunCard] or 180dp cards).
/// Guarantees that the first and last points are strictly preserved, while skipping
/// redundant intermediate points that are closer than [minDistanceDp] (default 2.0 dp).
class PathDecimator {
  PathDecimator._();

  /// Filters a sequence of screen canvas [Offset] coordinates so that intermediate
  /// points closer than [minDistanceDp] are skipped.
  static List<Offset> decimateScreenOffsets(
    List<Offset> raw, {
    double minDistanceDp = 2.0,
  }) {
    if (raw.length <= 2) return raw;

    final double minDistSq = minDistanceDp * minDistanceDp;
    final decimated = <Offset>[raw.first];
    Offset lastEmitted = raw.first;
    final int n = raw.length;

    for (int i = 1; i < n - 1; i++) {
      final pt = raw[i];
      final double dx = pt.dx - lastEmitted.dx;
      final double dy = pt.dy - lastEmitted.dy;

      if ((dx * dx + dy * dy) >= minDistSq) {
        decimated.add(pt);
        lastEmitted = pt;
      }
    }

    // Always preserve terminal point
    decimated.add(raw.last);
    return decimated;
  }

  /// Builds a [Path] from screen coordinates with on-the-fly 2dp decimation,
  /// avoiding unnecessary intermediate list allocations.
  static Path buildDecimatedPath(
    List<Offset> raw, {
    double minDistanceDp = 2.0,
    bool close = true,
  }) {
    final path = Path();
    if (raw.isEmpty) return path;

    path.moveTo(raw.first.dx, raw.first.dy);
    if (raw.length == 1) {
      if (close) path.close();
      return path;
    }

    final double minDistSq = minDistanceDp * minDistanceDp;
    Offset lastEmitted = raw.first;
    final int n = raw.length;

    for (int i = 1; i < n - 1; i++) {
      final pt = raw[i];
      final double dx = pt.dx - lastEmitted.dx;
      final double dy = pt.dy - lastEmitted.dy;

      if ((dx * dx + dy * dy) >= minDistSq) {
        path.lineTo(pt.dx, pt.dy);
        lastEmitted = pt;
      }
    }

    // Always line to the final point
    path.lineTo(raw.last.dx, raw.last.dy);

    if (close) {
      path.close();
    }
    return path;
  }
}
