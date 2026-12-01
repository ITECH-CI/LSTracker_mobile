import 'package:flutter_test/flutter_test.dart';
import 'package:lstracker/widgets/sample_list_item.dart';

void main() {
  group('SampleListItem.siteText', () {
    const names = {7: 'Site B'};

    test('nom porté par l’échantillon', () {
      expect(
        SampleListItem.siteText('Site A', 7, names),
        'Site de collecte: Site A',
      );
    });

    test('repris du référentiel local par identifiant', () {
      expect(
        SampleListItem.siteText('  ', 7, names),
        'Site de collecte: Site B',
      );
    });

    test('inconnu : « Non renseigné »', () {
      expect(
        SampleListItem.siteText(null, 99, names),
        'Site de collecte: Non renseigné',
      );
      expect(
        SampleListItem.siteText(null, null, names),
        'Site de collecte: Non renseigné',
      );
    });
  });
}
