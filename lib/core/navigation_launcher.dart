import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Solution de secours : ouvre l'itinéraire dans Google Maps.
///
/// Quand l'option « Passer par les repères » est active, les repères sont
/// transmis comme points de passage (maximum 9, limite de l'API Google Maps).
/// [origin] n'est ajouté que si la position de départ est connue ; sinon
/// Google Maps utilise la position actuelle de l'appareil.
Future<bool> ouvrirNavigation(
  LatLng destination, {
  LatLng? origin,
  List<LatLng> waypoints = const [],
}) async {
  const maxWaypoints = 9;
  final points = waypoints.take(maxWaypoints).toList();

  final buffer = StringBuffer(
    'https://www.google.com/maps/dir/?api=1'
    '&destination=${destination.latitude},${destination.longitude}'
    '&travelmode=driving',
  );
  if (origin != null) {
    buffer.write('&origin=${origin.latitude},${origin.longitude}');
  }
  if (points.isNotEmpty) {
    final encoded = points.map((p) => '${p.latitude},${p.longitude}').join('|');
    buffer.write('&waypoints=$encoded');
  }

  return launchUrl(
    Uri.parse(buffer.toString()),
    mode: LaunchMode.externalApplication,
  );
}
