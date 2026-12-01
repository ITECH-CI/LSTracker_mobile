import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/widgets/sample_recap.dart';

Sample _s(String id, {int? km, String? pickup, String? accepted}) => Sample(
  uuid: 'u-$id',
  sampleIdentifier: id,
  sampleType: 'CV',
  sampleNature: 'SANG TOTAL',
  collectionDate: '2026-11-01T10:00',
  pickupDate: pickup,
  acceptedDate: accepted,
  startMileage: km,
  dirty: 0,
);

List<RecapField> _fields(Sample s) => [
  RecapField.kmArrival(s),
  RecapField.prelevement(s),
  RecapField.collecte(s),
];

Future<void> _pump(WidgetTester t, List<Sample> samples) => t.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: SampleRecapPanel(samples: samples, fields: _fields),
      ),
    ),
  ),
);

Finder _rich(String text) => find.textContaining(text, findRichText: true);

void main() {
  testWidgets('rappelle kilométrage, prélèvement et collecte', (t) async {
    await _pump(t, [_s('S1', km: 1234, pickup: '2026-11-02 08:30')]);
    expect(find.text('Informations enregistrées'), findsOneWidget);
    expect(_rich('Kilométrage d’arrivée sur site : 1234 km'), findsOneWidget);
    expect(
      _rich('Prélèvement : CV · SANG TOTAL le 01/11/2026 à 10:00'),
      findsOneWidget,
    );
    expect(_rich('Collecte : 02/11/2026 à 08:30'), findsOneWidget);
  });

  testWidgets('valeur absente : « Non renseigné »', (t) async {
    await _pump(t, [_s('S1')]);
    expect(
      _rich('Kilométrage d’arrivée sur site : Non renseigné'),
      findsOneWidget,
    );
    expect(_rich('Collecte : Non renseigné'), findsOneWidget);
  });

  testWidgets('au-delà de trois échantillons, le rappel est replié', (t) async {
    await _pump(t, [for (var i = 1; i <= 4; i++) _s('S$i', km: i)]);
    expect(
      find.text('Informations enregistrées (4 échantillons)'),
      findsOneWidget,
    );
    expect(_rich('1 km'), findsNothing);
    await t.tap(find.byType(ExpansionTile));
    await t.pumpAndSettle();
    expect(find.text('S4 (CV)'), findsOneWidget);
    expect(_rich('4 km'), findsOneWidget);
  });

  test('date d’acceptation', () {
    final f = RecapField.acceptation(_s('S1', accepted: '2026-11-03T09:15'));
    expect(f.value, '03/11/2026 à 09:15');
  });
}
