import 'package:flutter_test/flutter_test.dart';
import 'package:territory_runner/core/utils/path_decimator.dart';

void main() {
  group('PathDecimator Performance & Smoothness Tests', () {
    test('returns original points when input length <= 2', () {
      final single = [const Offset(10, 10)];
      expect(
        PathDecimator.decimateScreenOffsets(single, minDistanceDp: 2.0),
        single,
      );

      final pair = [const Offset(10, 10), const Offset(11, 11)];
      expect(
        PathDecimator.decimateScreenOffsets(pair, minDistanceDp: 2.0),
        pair,
      );
    });

    test('decimates 10,000 dense points down by over 95% on screen canvas', () {
      // Synthesize 10,000 points spanning a 64x64 thumbnail (steps of 0.0064 dp)
      final raw = List.generate(
        10000,
        (i) => Offset(8.0 + (i / 10000.0) * 48.0, 8.0 + (i / 10000.0) * 48.0),
      );

      final decimated = PathDecimator.decimateScreenOffsets(
        raw,
        minDistanceDp: 2.0,
      );

      // Should retain first and last points exactly
      expect(decimated.first, raw.first);
      expect(decimated.last, raw.last);

      // 48dp diagonal length / 2dp step threshold ~ 34 points max
      expect(decimated.length, lessThan(40));
      expect(decimated.length, greaterThan(20));

      // Every intermediate step must be at least 2.0 dp apart
      for (int i = 0; i < decimated.length - 2; i++) {
        final d = (decimated[i + 1] - decimated[i]).distance;
        expect(d, greaterThanOrEqualTo(2.0 - 1e-6));
      }
    });

    test(
      'preserves distinct turns while filtering redundant collinear points',
      () {
        // 100 points on segment A (0,0) -> (20,0), then 100 points (20,0) -> (20,20)
        final points = <Offset>[];
        for (int i = 0; i < 100; i++) {
          points.add(Offset(i * 0.2, 0.0));
        }
        for (int i = 1; i <= 100; i++) {
          points.add(Offset(20.0, i * 0.2));
        }

        final decimated = PathDecimator.decimateScreenOffsets(
          points,
          minDistanceDp: 2.0,
        );

        expect(decimated.first, points.first);
        expect(decimated.last, points.last);
        expect(decimated.length, lessThan(25));
      },
    );
  });
}
