import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/landmark.dart';

class RouteStep {
  final String instruction;
  final double distanceMeters; // longueur de ce tronçon
  final LatLng location; // endroit de la manœuvre

  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.location,
  });
}

/// Point de passage d'un itinéraire : un repère positionné.
class RouteWaypoint {
  final LatLng position;
  final String nom;
  final String? landmarkId;
  final String? photoUrl;
  final String? description;

  const RouteWaypoint({
    required this.position,
    required this.nom,
    this.landmarkId,
    this.photoUrl,
    this.description,
  });

  factory RouteWaypoint.fromLandmark(Landmark landmark) => RouteWaypoint(
        position: LatLng(landmark.latitude!, landmark.longitude!),
        nom: landmark.name,
        landmarkId: landmark.id,
        photoUrl: landmark.photoUrl,
        description: landmark.description,
      );
}

/// Repère réellement traversé, avec la distance entre le point demandé et la
/// route calculée par OSRM (`waypoints[].distance`).
class RouteTraversedWaypoint {
  final RouteWaypoint waypoint;
  final double distanceMeters;

  const RouteTraversedWaypoint({
    required this.waypoint,
    required this.distanceMeters,
  });

  bool get loinDeLaRoute => distanceMeters > 60;
}

class RouteResult {
  final List<LatLng> points;
  final List<RouteStep> steps;
  final double distanceMeters;
  final double durationSeconds;
  final List<RouteTraversedWaypoint> via;

  const RouteResult({
    required this.points,
    required this.steps,
    required this.distanceMeters,
    required this.durationSeconds,
    this.via = const [],
  });

  String get distanceText => formatDistance(distanceMeters);

  String get durationText {
    final min = (durationSeconds / 60).round();
    if (min < 60) return '$min min';
    return '${min ~/ 60} h ${min % 60} min';
  }

  bool get passeParDesReperes => via.isNotEmpty;

  bool get aUnRepereLoinDeLaRoute => via.any((v) => v.loinDeLaRoute);
}

/// Résultat de la sélection des repères utilisés comme points de passage.
class RepereViaSelection {
  final List<RouteWaypoint> via;

  /// Repères sans position : ils ne peuvent pas servir de point de passage.
  final int sansPosition;

  /// Repères ignorés car déjà dépassés ou trop proches d'un autre point.
  final int ignores;

  /// Repères retirés pour rester sous la limite de points OSRM.
  final int tronques;

  const RepereViaSelection({
    required this.via,
    required this.sansPosition,
    required this.ignores,
    required this.tronques,
  });
}

/// Résultat interne du filtrage d'une liste de points de passage.
class ViaFiltree {
  final List<RouteWaypoint> via;
  final int ignores;
  final int tronques;

  const ViaFiltree({
    required this.via,
    required this.ignores,
    required this.tronques,
  });
}

String formatDistance(double m) =>
    m >= 1000 ? '${(m / 1000).toStringAsFixed(1)} km' : '${m.round()} m';

String _instruction(
  String type,
  String? modifier,
  String name, {
  String? arriveLabel,
}) {
  final rue = name.isEmpty ? '' : ' sur $name';
  switch (type) {
    case 'depart':
      return 'Démarrez$rue';
    case 'arrive':
      return arriveLabel ?? 'Vous arrivez à destination';
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
      return 'Au rond-point, prenez la sortie$rue';
  }
  final dir = switch (modifier) {
    'left' => 'Tournez à gauche',
    'right' => 'Tournez à droite',
    'slight left' => 'Serrez légèrement à gauche',
    'slight right' => 'Serrez légèrement à droite',
    'sharp left' => 'Tournez franchement à gauche',
    'sharp right' => 'Tournez franchement à droite',
    'uturn' => 'Faites demi-tour',
    _ => 'Continuez tout droit',
  };
  return '$dir$rue';
}

/// Construit l'URL OSRM d'un itinéraire à plusieurs points.
///
/// OSRM attend l'ordre longitude,latitude et des points séparés par `;`.
Uri construireUrlOsrmVia(LatLng from, List<LatLng> via, LatLng to) {
  final points = <LatLng>[from, ...via, to];
  final coordinates =
      points.map((p) => '${p.longitude},${p.latitude}').join(';');
  return Uri.parse(
    'https://router.project-osrm.org/route/v1/driving/$coordinates'
    '?overview=full&geometries=geojson&steps=true',
  );
}

/// Analyse une réponse OSRM à un ou plusieurs tronçons.
///
/// Pour une route à plusieurs points, l'étape d'arrivée de chaque tronçon
/// intermédiaire nomme le repère atteint ; seule la dernière dit « Vous
/// arrivez à destination ». Fonction pure, exposée pour les tests.
RouteResult? analyserReponseOsrm(
  String body, {
  List<RouteWaypoint> via = const [],
}) {
  try {
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (data['code'] != 'Ok') return null;

    final routes = data['routes'] as List;
    if (routes.isEmpty) return null;
    final route = routes.first as Map<String, dynamic>;

    final geometry = route['geometry'] as Map<String, dynamic>?;
    final coords = ((geometry?['coordinates'] as List?) ?? const [])
        .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
        .toList();

    final steps = <RouteStep>[];
    final legs = (route['legs'] as List?) ?? const [];
    for (var legIndex = 0; legIndex < legs.length; legIndex++) {
      final leg = legs[legIndex] as Map<String, dynamic>;
      final estDernierTroncon = legIndex == legs.length - 1;
      String? arriveLabel;
      if (!estDernierTroncon) {
        arriveLabel = legIndex < via.length
            ? 'Vous arrivez au repère : ${via[legIndex].nom}'
            : 'Vous arrivez à un repère';
      }

      for (final rawStep in (leg['steps'] as List? ?? const [])) {
        final s = rawStep as Map<String, dynamic>;
        final m = s['maneuver'] as Map<String, dynamic>;
        final loc = m['location'] as List;
        steps.add(RouteStep(
          instruction: _instruction(
            m['type'] as String,
            m['modifier'] as String?,
            (s['name'] as String?) ?? '',
            arriveLabel: arriveLabel,
          ),
          distanceMeters: (s['distance'] as num?)?.toDouble() ?? 0,
          location:
              LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble()),
        ));
      }
    }

    final traverses = <RouteTraversedWaypoint>[];
    final waypoints = route['waypoints'];
    for (var i = 0; i < via.length; i++) {
      double distance = 0;
      if (waypoints is List) {
        final index = i + 1; // 0 = départ, dernier = arrivée
        if (index < waypoints.length) {
          final wp = waypoints[index];
          if (wp is Map<String, dynamic>) {
            distance = (wp['distance'] as num?)?.toDouble() ?? 0;
          }
        }
      }
      traverses.add(RouteTraversedWaypoint(
        waypoint: via[i],
        distanceMeters: distance,
      ));
    }

    return RouteResult(
      points: coords,
      steps: steps,
      distanceMeters: (route['distance'] as num?)?.toDouble() ?? 0,
      durationSeconds: (route['duration'] as num?)?.toDouble() ?? 0,
      via: traverses,
    );
  } catch (_) {
    return null;
  }
}

/// Répartit régulièrement [items] en gardant toujours le premier et le
/// dernier. Utilisé quand il y a plus de repères que de points autorisés.
List<T> _repartirPoints<T>(List<T> items, int max) {
  if (items.length <= max || max < 2) return List<T>.from(items);
  final indices = <int>{0, items.length - 1};
  for (var k = 1; k <= max - 2; k++) {
    indices.add(((items.length - 1) * k / (max - 1)).round());
  }
  final tries = indices.toList()..sort();
  return [for (final i in tries) items[i]];
}

/// Filtre une liste de points de passage selon la règle unique de l'app.
///
/// 1. Si la position de l'utilisateur est connue, on retire les repères qui
///    précèdent le repère le plus proche : ils sont considérés comme déjà
///    dépassés, ce qui évite de faire demi-tour au démarrage.
/// 2. On ignore un repère à moins de 30 m de l'utilisateur, de la destination,
///    ou du repère précédent déjà retenu.
/// 3. On plafonne à [maxVia] points en gardant le premier, le dernier et une
///    répartition régulière des autres.
ViaFiltree filtrerViaUtilisables({
  required List<RouteWaypoint> candidats,
  required LatLng? positionUtilisateur,
  required LatLng destination,
  int maxVia = 8,
  double seuilProximite = 30,
}) {
  if (candidats.isEmpty) {
    return const ViaFiltree(via: [], ignores: 0, tronques: 0);
  }
  const dist = Distance();

  var apresPasses = List<RouteWaypoint>.from(candidats);
  var ignoresPasses = 0;
  if (positionUtilisateur != null && apresPasses.length > 1) {
    var indexPlusProche = 0;
    var distanceMin = double.infinity;
    for (var i = 0; i < apresPasses.length; i++) {
      final d = dist.as(
        LengthUnit.Meter,
        positionUtilisateur,
        apresPasses[i].position,
      );
      if (d < distanceMin) {
        distanceMin = d;
        indexPlusProche = i;
      }
    }
    if (indexPlusProche > 0) {
      ignoresPasses = indexPlusProche;
      apresPasses = apresPasses.sublist(indexPlusProche);
    }
  }

  final retenus = <RouteWaypoint>[];
  var ignoresProches = 0;
  for (final waypoint in apresPasses) {
    if (positionUtilisateur != null &&
        dist.as(LengthUnit.Meter, positionUtilisateur, waypoint.position) <
            seuilProximite) {
      ignoresProches++;
      continue;
    }
    if (dist.as(LengthUnit.Meter, destination, waypoint.position) <
        seuilProximite) {
      ignoresProches++;
      continue;
    }
    if (retenus.isNotEmpty &&
        dist.as(LengthUnit.Meter, retenus.last.position, waypoint.position) <
            seuilProximite) {
      ignoresProches++;
      continue;
    }
    retenus.add(waypoint);
  }

  final tronques = retenus.length > maxVia ? retenus.length - maxVia : 0;
  final via = tronques > 0 ? _repartirPoints(retenus, maxVia) : retenus;

  return ViaFiltree(
    via: via,
    ignores: ignoresPasses + ignoresProches,
    tronques: tronques,
  );
}

/// Sélectionne les repères positionnés à utiliser comme points de passage.
///
/// Source de vérité unique, partagée par le calcul d'itinéraire et le guidage.
RepereViaSelection selectionnerRepereVia({
  required List<Landmark> landmarks,
  required LatLng? positionUtilisateur,
  required LatLng destination,
  int maxVia = 8,
}) {
  final positionnes = landmarks
      .where((l) => l.latitude != null && l.longitude != null)
      .toList()
    ..sort((a, b) => a.positionOrder.compareTo(b.positionOrder));

  final candidats = positionnes.map(RouteWaypoint.fromLandmark).toList();
  final filtree = filtrerViaUtilisables(
    candidats: candidats,
    positionUtilisateur: positionUtilisateur,
    destination: destination,
    maxVia: maxVia,
  );

  return RepereViaSelection(
    via: filtree.via,
    sansPosition: landmarks.length - positionnes.length,
    ignores: filtree.ignores,
    tronques: filtree.tronques,
  );
}

class RouteService {
  /// Nombre maximum de points de passage pour rester à 10 points OSRM
  /// (départ + repères + arrivée).
  static const int maxVia = 8;

  /// Retourne null si aucun itinéraire n'est trouvé ou en cas d'erreur réseau.
  static Future<RouteResult?> getRoute(LatLng from, LatLng to) async {
    // OSRM attend l'ordre longitude,latitude.
    final url = construireUrlOsrmVia(from, const [], to);

    try {
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return analyserReponseOsrm(res.body);
    } catch (_) {
      return null;
    }
  }

  /// Calcule un itinéraire passant par [via], dans l'ordre fourni.
  ///
  /// [via] doit contenir au plus [maxVia] repères ; les points excédentaires
  /// sont répartis régulièrement pour ne jamais dépasser 10 points OSRM.
  /// Retourne null en cas d'erreur réseau ou d'absence d'itinéraire.
  static Future<RouteResult?> getRouteVia(
    LatLng from,
    List<RouteWaypoint> via,
    LatLng to,
  ) async {
    final utilises = via.length > maxVia ? _repartirPoints(via, maxVia) : via;
    final url = construireUrlOsrmVia(
      from,
      utilises.map((w) => w.position).toList(),
      to,
    );

    try {
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return analyserReponseOsrm(res.body, via: utilises);
    } catch (_) {
      return null;
    }
  }
}
