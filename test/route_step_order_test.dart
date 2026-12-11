import 'package:carnet_adresses_repere/models/route_step.dart';
import 'package:flutter_test/flutter_test.dart';

RouteStep _etape(int ordre) => RouteStep(
      addressId: 'adresse-1',
      stepOrder: ordre,
      instruction: 'Étape $ordre',
    );

void main() {
  group('prochainNumeroEtape (RG24)', () {
    test('adresse sans étape : numéro 1', () {
      expect(prochainNumeroEtape(const <RouteStep>[]), 1);
    });

    test('étapes contiguës : plus grand numéro + 1', () {
      expect(prochainNumeroEtape([_etape(1), _etape(2), _etape(3)]), 4);
    });

    test("après suppression d'une étape intermédiaire : pas de doublon", () {
      // Il reste les étapes 1 et 3 : « nombre d'étapes + 1 » donnerait 3,
      // déjà utilisé, ce que refuse UNIQUE (address_id, step_order).
      final restantes = [_etape(1), _etape(3)];
      expect(prochainNumeroEtape(restantes), 4);
      expect(restantes.map((e) => e.stepOrder), isNot(contains(4)));
    });

    test("l'ordre de la liste n'a pas d'importance", () {
      expect(prochainNumeroEtape([_etape(5), _etape(2)]), 6);
    });
  });
}
