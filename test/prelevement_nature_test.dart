import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/data/models/sample.dart';
import 'package:lstracker/widgets/sample_list_item.dart';
import 'package:lstracker/widgets/sample_recap.dart';

const _date = '01/11/2026 à 10:00';

Sample _s({String? type, String? nature, String? collected}) => Sample(
  uuid: 'u',
  sampleIdentifier: 'S1',
  sampleType: type,
  sampleNature: nature,
  collectionDate: collected,
  dirty: 0,
);

Future<void> _pumpLine(WidgetTester t, String? nature, String? date) =>
    t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SampleListItem(
            title: 'S1',
            sampleType: 'CV',
            lines: [SampleListItem.prelevementLine(nature, date)],
          ),
        ),
      ),
    );

Future<void> _pumpRecap(WidgetTester t, Sample s) => t.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SampleRecapPanel(
        samples: [s],
        fields: (s) => [RecapField.prelevement(s)],
      ),
    ),
  ),
);

Finder _rich(String text) => find.textContaining(text, findRichText: true);

/// Morceau [text] du texte riche affiché, pour vérifier son style.
TextSpan _span(WidgetTester t, String text) {
  for (final w in t.widgetList<RichText>(find.byType(RichText))) {
    TextSpan? found;
    w.text.visitChildren((s) {
      if (s is TextSpan && s.text == text) {
        found = s;
        return false;
      }
      return true;
    });
    if (found != null) return found!;
  }
  throw StateError('morceau absent : $text');
}

void main() {
  group('liste : ligne « Prélèvement »', () {
    testWidgets('nature renseignée : rendu inchangé', (t) async {
      await _pumpLine(t, 'PLASMA', _date);
      expect(_rich('Prélèvement: PLASMA le $_date'), findsOneWidget);
      expect(_span(t, 'PLASMA').style?.fontStyle, isNot(FontStyle.italic));
    });

    testWidgets('nature vide : « Nature non renseignée » grisé, en italique, '
        'suivi de la date', (t) async {
      await _pumpLine(t, '  ', _date);
      expect(
        _rich('Prélèvement: Nature non renseignée le $_date'),
        findsOneWidget,
      );
      expect(
        _span(t, 'Nature non renseignée').style?.fontStyle,
        FontStyle.italic,
      );
    });

    testWidgets('nature et date absentes : la ligne reste', (t) async {
      await _pumpLine(t, null, null);
      expect(_rich('Prélèvement: Nature non renseignée'), findsOneWidget);
    });
  });

  group('récapitulatif : type et nature', () {
    testWidgets('nature renseignée : « CV · PLASMA le … »', (t) async {
      await _pumpRecap(
        t,
        _s(type: 'CV', nature: 'PLASMA', collected: '2026-11-01T10:00'),
      );
      expect(_rich('Prélèvement : CV · PLASMA le $_date'), findsOneWidget);
    });

    testWidgets('nature vide : type, nature non renseignée, date', (t) async {
      await _pumpRecap(
        t,
        _s(type: 'EID', nature: '', collected: '2026-11-01T10:00'),
      );
      expect(
        _rich('Prélèvement : EID · Nature non renseignée le $_date'),
        findsOneWidget,
      );
      expect(
        _span(t, 'Nature non renseignée').style?.fontStyle,
        FontStyle.italic,
      );
    });

    testWidgets('type seul', (t) async {
      await _pumpRecap(t, _s(type: 'CV'));
      expect(_rich('Prélèvement : CV · Nature non renseignée'), findsOneWidget);
      expect(_rich(' le '), findsNothing);
    });
  });

  test('sans type : nature seule, sans séparateur', () {
    final parts = SampleListItem.prelevementParts(nature: 'DBS', date: _date);
    expect(parts.map((p) => p.text).join(), 'DBS le $_date');
    expect(parts.any((p) => p.muted), isFalse);
  });
}
