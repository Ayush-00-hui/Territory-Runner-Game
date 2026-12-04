import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:territory_runner/core/utils/territory_area_label.dart';
import 'package:territory_runner/features/history/widgets/run_share_card_modal.dart';
import 'package:territory_runner/features/home/widgets/last_territory_run_card.dart';
import 'package:territory_runner/models/runner_profile.dart';
import 'package:territory_runner/models/territory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Territory Share Card & Last Run Upgrade', () {
    final sampleLoop = [
      const LatLng(29.2183, 77.0189),
      const LatLng(29.2195, 77.0189),
      const LatLng(29.2195, 77.0205),
      const LatLng(29.2183, 77.0205),
    ];

    test('TerritoryAreaLabel resolves area name and formats area cleanly', () {
      expect(
        TerritoryAreaLabel.resolve(points: sampleLoop),
        startsWith('Area 29.22°N'),
      );
      expect(
        TerritoryAreaLabel.resolve(
          explicitName: 'Model Town Loop',
          points: sampleLoop,
        ),
        equals('Model Town Loop'),
      );
      expect(TerritoryAreaLabel.formatAreaSqMeters(45000), equals('45,000 M²'));
      expect(TerritoryAreaLabel.formatAreaSqMeters(250000), equals('0.25 KM²'));
    });

    testWidgets(
      'RunShareCardPreview renders area name, claimed area, and replays smoothly',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: RunShareCardPreview(
                  distanceKm: 2.40,
                  durationSeconds: 720,
                  areaSqMeters: 18500,
                  points: sampleLoop,
                  callsign: 'Ayush',
                  capturedAt: DateTime(2026, 12, 4, 18, 30),
                  theme: ShareCardTheme.athleticDark,
                  areaName: 'Sector 13 Loop',
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Sector 13 Loop'), findsOneWidget);
        expect(find.text('18,500 M²'), findsOneWidget);
        expect(find.text('2.40 KM'), findsOneWidget);
        expect(find.text('AYUSH'), findsOneWidget);

        // Tap card to replay loop animation cleanly
        await tester.tap(find.byType(RunShareCardPreview));
        await tester.pumpAndSettle();
        expect(find.text('Closed loop'), findsOneWidget);
      },
    );

    testWidgets(
      'LastTerritoryRunCard shows last territory loop, area covered, and share toggle',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final territory = Territory(
          id: 't-last-1',
          ownerId: 'u-1',
          polygon: sampleLoop,
          areaSqMeters: 24500,
          capturedAt: DateTime(2026, 12, 4, 19, 0),
        );
        final profile = RunnerProfile(
          id: 'u-1',
          username: 'Ayush',
          faction: 'Vanguard',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: LastTerritoryRunCard(
                  profile: profile,
                  territories: [territory],
                  onStartRun: () {},
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('24,500 M²'), findsOneWidget);
        expect(find.text('Share card'), findsOneWidget);
        expect(find.text('Run & defend'), findsOneWidget);
        expect(find.text('Share to feed'), findsOneWidget);
      },
    );

    test('RunShareCardRenderer generates valid 1080x1080 PNG bytes', () async {
      final bytes = await RunShareCardRenderer(
        distanceKm: 1.5,
        durationSeconds: 450,
        areaSqMeters: 12000,
        points: sampleLoop,
        callsign: 'Ayush',
        capturedAt: DateTime(2026, 12, 4, 20, 0),
        areaName: 'Sector 13 Park',
      ).render();
      expect(bytes.length, greaterThan(10000));
    });
  });
}
