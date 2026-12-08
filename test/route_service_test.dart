import 'package:carnet_adresses_repere/core/route_service.dart';
import 'package:carnet_adresses_repere/models/landmark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

/// Repère positionné, pratique pour les tests de sélection.
Landmark _repere(
  String id,
  int ordre,
  double lat,
  double lng, {
  String? nom,
}) {
  return Landmark(
    id: id,
    addressId: 'adresse',
    name: nom ?? 'Repère $id',
    latitude: lat,
    longitude: lng,
    positionOrder: ordre,
  );
}

RouteWaypoint _point(double lat, double lng, {String nom = 'Point'}) =>
    RouteWaypoint(position: LatLng(lat, lng), nom: nom);

/// Réponse OSRM minimale à plusieurs tronçons.
///
/// [legs] contient, pour chaque tronçon, la liste des noms de rue des
/// manœuvres intermédiaires. Chaque tronçon se termine par une manœuvre
/// `arrive` dont le libellé doit dépendre du repère visé.
String _reponseOsrm({
  required int nombreVia,
  double distance = 1200,
  double duration = 180,
  List<double> distancesWaypoints = const [],
}) {
  final legs = <Map<String, dynamic>>[];
  final totalLegs = nombreVia + 1;

  for (var leg = 0; leg < totalLegs; leg++) {
    legs.add({
      'steps': [
        {
          'distance': 100,
          'name': 'Rue du départ',
          'maneuver': {
            'type': 'depart',
            'modifier': null,
            'location': [2.0 + leg, 48.0],
          },
        },
        {
          'distance': 50,
          'name': 'Rue intermédiaire',
          'maneuver': {
            'type': 'turn',
            'modifier': 'right',
            'location': [2.1 + leg, 48.1],
          },
        },
        {
          'distance': 0,
          'name': '',
          'maneuver': {
            'type': 'arrive',
            'modifier': null,
            'location': [2.2 + leg, 48.2],
          },
        },
      ],
    });
  }

  final waypoints = <Map<String, dynamic>>[
    {'distance': 0},
    for (var i = 0; i < nombreVia; i++)
      {
        'distance': i < distancesWaypoints.length ? distancesWaypoints[i] : 5.0,
      },
    {'distance': 0},
  ];

  return '''
{
  "code": "Ok",
  "routes": [
    {
      "distance": $distance,
      "duration": $duration,
      "geometry": {
        "coordinates": [[2.0, 48.0], [2.5, 48.5], [3.0, 49.0]]
      },
      "legs": ${_json(legs)},
      "waypoints": ${_json(waypoints)}
    }
  ]
}
''';
}

String _json(Object? value) {
  // Encodage minimal suffisant pour construire les fixtures ci-dessus.
  if (value is String) return '"${value.replaceAll('"', r'\"')}"';
  if (value is num || value is bool) return '$value';
  if (value == null) return 'null';
  if (value is List) return '[${value.map((e) => _json(e)).join(',')}]';
  if (value is Map) {
    return '{${value.entries.map((e) => '"${e.key}":${_json(e.value)}').join(',')}}';
  }
  throw ArgumentError('Type non géré : ${value.runtimeType}');
}

void main() {
  group('construireUrlOsrmVia', () {
    test('utilise l’ordre longitude,latitude et sépare les points par ;', () {
      final url = construireUrlOsrmVia(
        const LatLng(48.8566, 2.3522),
        const [LatLng(48.86, 2.36), LatLng(48.87, 2.37)],
        const LatLng(48.88, 2.38),
      );

      expect(url.host, 'router.project-osrm.org');
      expect(url.pathSegments.last,
          '2.3522,48.8566;2.36,48.86;2.37,48.87;2.38,48.88');
      expect(url.queryParameters['overview'], 'full');
      expect(url.queryParameters['geometries'], 'geojson');
      expect(url.queryParameters['steps'], 'true');
    });

    test('sans point de passage, contient départ puis arrivée', () {
      final url = construireUrlOsrmVia(
        const LatLng(48.8566, 2.3522),
        const [],
        const LatLng(48.88, 2.38),
      );

      expect(url.pathSegments.last, '2.3522,48.8566;2.38,48.88');
    });
  });

  group('analyserReponseOsrm', () {
    test('lit la géométrie, la distance et la durée', () {
      final resultat = analyserReponseOsrm(
        _reponseOsrm(nombreVia: 0, distance: 1500, duration: 240),
      );

      expect(resultat, isNotNull);
      expect(resultat!.points, hasLength(3));
      expect(resultat.points.first, const LatLng(48.0, 2.0));
      expect(resultat.points.last, const LatLng(49.0, 3.0));
      expect(resultat.distanceMeters, 1500);
      expect(resultat.durationSeconds, 240);
      expect(resultat.via, isEmpty);
      expect(resultat.passeParDesReperes, isFalse);
    });

    test('nomme chaque repère atteint et garde la destination pour la fin', () {
      final via = [
        _point(48.1, 2.1, nom: 'Boulangerie'),
        _point(48.2, 2.2, nom: 'Église'),
      ];
      final resultat = analyserReponseOsrm(
        _reponseOsrm(nombreVia: 2),
        via: via,
      );

      expect(resultat, isNotNull);
      final instructions = resultat!.steps.map((s) => s.instruction).toList();

      expect(instructions, contains('Vous arrivez au repère : Boulangerie'));
      expect(instructions, contains('Vous arrivez au repère : Église'));
      expect(instructions, contains('Vous arrivez à destination'));
      // La destination finale ne doit jamais être annoncée comme un repère.
      expect(
        instructions.where((i) => i == 'Vous arrivez à destination'),
        hasLength(1),
      );
    });

    test('associe la distance OSRM de chaque repère', () {
      final via = [
        _point(48.1, 2.1, nom: 'Un'),
        _point(48.2, 2.2, nom: 'Deux'),
      ];
      final resultat = analyserReponseOsrm(
        _reponseOsrm(nombreVia: 2, distancesWaypoints: [12.5, 74.0]),
        via: via,
      );

      expect(resultat!.via, hasLength(2));
      expect(resultat.via[0].waypoint.nom, 'Un');
      expect(resultat.via[0].distanceMeters, 12.5);
      expect(resultat.via[0].loinDeLaRoute, isFalse);
      expect(resultat.via[1].waypoint.nom, 'Deux');
      expect(resultat.via[1].distanceMeters, 74.0);
      expect(resultat.via[1].loinDeLaRoute, isTrue);
      expect(resultat.aUnRepereLoinDeLaRoute, isTrue);
    });

    test('retourne null sur code d’erreur ou JSON invalide', () {
      expect(analyserReponseOsrm('{"code":"NoRoute"}'), isNull);
      expect(analyserReponseOsrm('pas du json'), isNull);
      expect(analyserReponseOsrm('{"code":"Ok","routes":[]}'), isNull);
    });
  });

  group('filtrerViaUtilisables', () {
    test('ignore les repères sans position en amont', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          _repere('a', 1, 48.1, 2.1),
          Landmark(
            id: 'sans',
            addressId: 'adresse',
            name: 'Sans position',
            positionOrder: 2,
          ),
          _repere('b', 3, 48.2, 2.2),
        ],
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.3, 2.3),
      );

      expect(selection.sansPosition, 1);
      expect(selection.via.map((v) => v.landmarkId), ['a', 'b']);
    });

    test('trie les repères par position_order, pas par ordre d’arrivée', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          _repere('trois', 3, 48.3, 2.3),
          _repere('un', 1, 48.1, 2.1),
          _repere('deux', 2, 48.2, 2.2),
        ],
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.4, 2.4),
      );

      expect(selection.via.map((v) => v.landmarkId), ['un', 'deux', 'trois']);
    });

    test('retire les repères déjà dépassés avant le plus proche', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          _repere('derriere', 1, 47.9, 1.9),
          _repere('proche', 2, 48.001, 2.001),
          _repere('devant', 3, 48.2, 2.2),
        ],
        // L'utilisateur se trouve juste à côté de « proche ».
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.3, 2.3),
      );

      expect(selection.via.map((v) => v.landmarkId), ['proche', 'devant']);
      expect(selection.ignores, greaterThanOrEqualTo(1));
    });

    test('ignore les points trop proches du départ ou de la destination', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          _repere('depart', 1, 48.0001, 2.0001),
          _repere('milieu', 2, 48.1, 2.1),
          _repere('arrivee', 3, 48.2999, 2.2999),
        ],
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.3, 2.3),
      );

      expect(selection.via.map((v) => v.landmarkId), ['milieu']);
      expect(selection.ignores, 2);
    });

    test('ignore un repère trop proche du repère précédent retenu', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          _repere('un', 1, 48.1, 2.1),
          _repere('collé', 2, 48.1001, 2.1001),
          _repere('deux', 3, 48.2, 2.2),
        ],
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.3, 2.3),
      );

      expect(selection.via.map((v) => v.landmarkId), ['un', 'deux']);
      expect(selection.ignores, 1);
    });

    test('plafonne à 8 points en gardant premier et dernier', () {
      final landmarks = [
        for (var i = 0; i < 12; i++)
          _repere('r$i', i, 48.01 + i * 0.01, 2.01 + i * 0.01),
      ];

      final selection = selectionnerRepereVia(
        landmarks: landmarks,
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(49.0, 3.0),
      );

      expect(selection.via, hasLength(8));
      expect(selection.via.first.landmarkId, 'r0');
      expect(selection.via.last.landmarkId, 'r11');
      expect(selection.tronques, 4);
    });

    test('sans repère positionné, la sélection reste vide', () {
      final selection = selectionnerRepereVia(
        landmarks: [
          Landmark(addressId: 'adresse', name: 'Un', positionOrder: 1),
          Landmark(addressId: 'adresse', name: 'Deux', positionOrder: 2),
        ],
        positionUtilisateur: const LatLng(48.0, 2.0),
        destination: const LatLng(48.3, 2.3),
      );

      expect(selection.via, isEmpty);
      expect(selection.sansPosition, 2);
      expect(selection.ignores, 0);
    });
  });
}
