import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/app_haptics.dart';
import '../../core/navigation_launcher.dart';
import '../../core/route_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../ui/app_button.dart';
import '../../ui/app_feedback.dart';
import '../../ui/screen_protection.dart';
import '../../widgets/carte_widget.dart';
import '../../widgets/map_marker.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({
    super.key,
    required this.destination,
    this.nom,
    this.protegerCapture = false,
    this.via = const [],
  });

  final LatLng destination;
  final String? nom;

  /// Repères de passage, dans l'ordre du trajet. Sans ce paramètre, le
  /// comportement est identique au guidage direct.
  final List<RouteWaypoint> via;

  /// Vrai quand le guidage concerne une adresse privée consultée par un
  /// non-propriétaire : l'écran reste protégé même ouvert depuis un lien.
  final bool protegerCapture;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with SingleTickerProviderStateMixin {
  static const _dist = Distance();

  final MapController _map = MapController();
  late final AnimationController _camera = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  LatLng? _cameraFrom;
  LatLng? _cameraTo;
  double _cameraFromZoom = 17;
  double _cameraToZoom = 17;
  StreamSubscription<Position>? _sub;

  RouteResult? _route;
  LatLng? _pos;
  int _next = 1; // index de la prochaine manœuvre (0 = départ)
  bool _loading = true;
  bool _arrived = false;
  bool _suivre = true;
  String? _erreur;
  DateTime _dernierRecalcul = DateTime.fromMillisecondsSinceEpoch(0);
  List<RouteWaypoint> _via = [];
  int _viaTotal = 0;
  bool _viaIndisponible = false;

  @override
  void initState() {
    super.initState();
    _via = List<RouteWaypoint>.from(widget.via);
    _viaTotal = _via.length;
    _camera.addListener(_onCameraTick);
    _demarrer();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _camera.dispose();
    _map.dispose();
    super.dispose();
  }

  void _onCameraTick() {
    final from = _cameraFrom;
    final to = _cameraTo;
    if (from == null || to == null) return;
    final t = Curves.easeOutCubic.transform(_camera.value);
    final point = LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
    final zoom = _cameraFromZoom + (_cameraToZoom - _cameraFromZoom) * t;
    try {
      _map.move(point, zoom);
    } catch (_) {}
  }

  /// Déplacement animé de la carte, jamais un saut brutal.
  void _animateCameraTo(LatLng point, double zoom) {
    if (AppMotion.reduit(context)) {
      try {
        _map.move(point, zoom);
      } catch (_) {}
      return;
    }
    _cameraFrom = _map.camera.center;
    _cameraTo = point;
    _cameraFromZoom = _map.camera.zoom;
    _cameraToZoom = zoom;
    _camera.forward(from: 0);
  }

  Future<void> _demarrer() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return _echec('Activez le GPS pour démarrer le guidage.');
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return _echec('Autorisez la localisation pour démarrer le guidage.');
    }

    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      _pos = LatLng(p.latitude, p.longitude);
    } catch (_) {
      return _echec('Impossible de récupérer votre position actuelle.');
    }

    _filtrerVia();
    _viaTotal = _via.length;
    if (!await _calculer()) {
      return _echec('Aucun itinéraire trouvé. Essayez le bouton Naviguer.');
    }

    if (!mounted) return;
    setState(() => _loading = false);

    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5, // mise à jour tous les 5 m
      ),
    ).listen(_onPosition);
  }

  /// Applique la règle de sélection partagée aux repères restants : on retire
  /// ceux déjà dépassés et ceux trop proches les uns des autres.
  void _filtrerVia() {
    final pos = _pos;
    if (pos == null || _via.isEmpty) return;
    _via = filtrerViaUtilisables(
      candidats: _via,
      positionUtilisateur: pos,
      destination: widget.destination,
    ).via;
  }

  void _echec(String message) {
    if (!mounted) return;
    setState(() {
      _erreur = message;
      _loading = false;
    });
  }

  Future<bool> _calculer() async {
    final pos = _pos;
    if (pos == null) return false;

    RouteResult? route;
    if (_via.isNotEmpty) {
      route = await RouteService.getRouteVia(pos, _via, widget.destination);
      if (route == null) {
        route = await RouteService.getRoute(pos, widget.destination);
        _viaIndisponible = route != null;
      } else {
        _viaIndisponible = false;
      }
    } else {
      route = await RouteService.getRoute(pos, widget.destination);
      _viaIndisponible = false;
    }

    if (route == null || route.steps.isEmpty) return false;
    if (!mounted) return false;
    final itineraire = route;
    setState(() {
      _route = itineraire;
      _next = itineraire.steps.length > 1 ? 1 : 0;
    });
    if (_viaIndisponible) {
      AppSnack.warning(
        context,
        'Aucun itinéraire par les repères. Le trajet direct est utilisé.',
      );
    }
    return true;
  }

  void _onPosition(Position p) {
    if (!mounted || _route == null || _arrived) return;
    final pos = LatLng(p.latitude, p.longitude);
    final steps = _route!.steps;

    // Manœuvre franchie ?
    while (_next < steps.length - 1 &&
        _dist.as(LengthUnit.Meter, pos, steps[_next].location) < 25) {
      _next++;
    }

    // Repère franchi ? On avance même si un repère a été ignoré au départ.
    final atteints = <String>[];
    while (_via.isNotEmpty &&
        _dist.as(LengthUnit.Meter, pos, _via.first.position) < 30) {
      atteints.add(_via.removeAt(0).nom);
    }
    if (atteints.isNotEmpty) {
      AppHaptics.lightImpact();
      if (mounted) {
        AppSnack.success(
          context,
          atteints.length == 1
              ? 'Repère atteint : ${atteints.first}'
              : 'Repères atteints : ${atteints.join(', ')}',
        );
      }
    }

    // Arrivée finale uniquement à moins de 30 m de la destination.
    if (_dist.as(LengthUnit.Meter, pos, widget.destination) < 30) {
      setState(() {
        _pos = pos;
        _arrived = true;
      });
      return;
    }

    setState(() => _pos = pos);

    if (_suivre) {
      try {
        _map.move(pos, 17);
      } catch (_) {}
    }

    // Hors itinéraire ? On recalcule (au plus une fois toutes les 15 s) en ne
    // conservant que les repères pas encore franchis.
    if (_ecartItineraire(pos) > 60 &&
        DateTime.now().difference(_dernierRecalcul).inSeconds > 15) {
      _dernierRecalcul = DateTime.now();
      _filtrerVia();
      _calculer();
    }
  }

  double _ecartItineraire(LatLng pos) {
    double min = double.infinity;
    for (final pt in _route!.points) {
      final d = _dist.as(LengthUnit.Meter, pos, pt);
      if (d < min) min = d;
    }
    return min;
  }

  double get _distanceRestante {
    final steps = _route!.steps;
    double total = _dist.as(LengthUnit.Meter, _pos!, steps[_next].location);
    for (var i = _next + 1; i < steps.length; i++) {
      total += steps[i].distanceMeters;
    }
    return total;
  }

  RouteWaypoint? get _prochainRepere {
    if (_arrived || _viaIndisponible || _via.isEmpty) return null;
    return _via.first;
  }

  Widget _proteger(Widget ecran) => ScreenProtection(
        enabled: widget.protegerCapture,
        child: ecran,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_loading) {
      return _proteger(
        const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (_erreur != null) {
      return _proteger(
        Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_erreur!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  AppButton.primary(
                    onPressed: () => ouvrirNavigation(
                      widget.destination,
                      origin: _pos,
                      waypoints: _via.map((w) => w.position).toList(),
                    ),
                    icon: Icons.map,
                    label: 'Ouvrir dans Google Maps',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final route = _route!;
    final step = route.steps[_next];
    final restante = _distanceRestante;
    final dureeRestante = route.distanceMeters == 0
        ? 0.0
        : route.durationSeconds * restante / route.distanceMeters;
    final minutes = (dureeRestante / 60).ceil();
    final versManoeuvre = _dist.as(LengthUnit.Meter, _pos!, step.location);
    final prochainRepere = _prochainRepere;
    final versRepere = prochainRepere == null
        ? null
        : _dist.as(LengthUnit.Meter, _pos!, prochainRepere.position);
    final indexRepere =
        _viaTotal == 0 ? 0 : (_viaTotal - _via.length + 1).clamp(1, _viaTotal);
    final bandeauVisible = prochainRepere != null &&
        versRepere != null &&
        versRepere < 150 &&
        (prochainRepere.photoUrl != null ||
            (prochainRepere.description != null &&
                prochainRepere.description!.isNotEmpty));

    return _proteger(
      Scaffold(
        body: Stack(
          children: [
            CarteWidget(
              centre: _pos!,
              zoom: 17,
              controller: _map,
              polylines: [
                Polyline(
                  points: route.points,
                  strokeWidth: 9,
                  color: Colors.white,
                ),
                Polyline(
                  points: route.points,
                  strokeWidth: 6,
                  color: AppColors.primary,
                ),
              ],
              marqueurs: [
                Marker(
                  point: widget.destination,
                  width: 40,
                  height: 40,
                  child: const AppMapMarker(
                    icon: Icons.location_pin,
                    color: AppColors.error,
                    size: 32,
                  ),
                ),
                for (var i = 0; i < _via.length; i++)
                  Marker(
                    point: _via[i].position,
                    width: 36,
                    height: 36,
                    child: AppNumberedMapMarker(
                      number: (_viaTotal - _via.length) + i + 1,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                Marker(
                  point: _pos!,
                  width: 40,
                  height: 40,
                  child: const AppMapMarker(
                    icon: Icons.navigation,
                    color: AppColors.primary,
                    size: 26,
                  ),
                ),
              ],
              onMapEvent: (event) {
                if (event.source == MapEventSource.onDrag) {
                  _camera.stop();
                  if (_suivre) setState(() => _suivre = false);
                }
              },
            ),

            // Bannière : prochaine manœuvre
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Card(
                  margin: const EdgeInsets.all(12),
                  color: scheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.turn_right,
                            size: 32, color: scheme.onPrimaryContainer),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedSwitcher(
                                duration: AppMotion.duree(
                                  context,
                                  const Duration(milliseconds: 150),
                                ),
                                switchInCurve: AppMotion.entree,
                                switchOutCurve: AppMotion.sortie,
                                child: Text(
                                  _arrived
                                      ? 'Vous êtes arrivé'
                                      : '${step.instruction}\ndans ${formatDistance(versManoeuvre)}',
                                  key: ValueKey(
                                    _arrived
                                        ? 'arrive'
                                        : '${_next}_${step.instruction}',
                                  ),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                              if (!_arrived && prochainRepere != null) ...[
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  'Prochain repère : ${prochainRepere.nom} '
                                  '($indexRepere sur $_viaTotal)'
                                  '${versRepere == null ? '' : ' • ${formatDistance(versRepere)}'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onPrimaryContainer
                                        .withValues(alpha: 0.82),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Barre du bas : reste à parcourir + quitter
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (bandeauVisible)
                      _BandeauRepere(waypoint: prochainRepere),
                    Card(
                      margin: const EdgeInsets.all(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _arrived
                                    ? (widget.nom ?? 'Destination atteinte')
                                    : '${formatDistance(restante)} • $minutes min',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                            AppButton.tonal(
                              onPressed: () => Navigator.of(context).pop(),
                              label: _arrived ? 'Terminer' : 'Quitter',
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: _suivre
            ? null
            : Padding(
                padding: EdgeInsets.only(bottom: bandeauVisible ? 164 : 80),
                child: AppIconButton(
                  icon: Icons.my_location,
                  tooltip: 'Recentrer sur ma position',
                  elevated: true,
                  backgroundColor:
                      scheme.surfaceContainerHigh.withValues(alpha: 0.94),
                  color: scheme.primary,
                  onPressed: () {
                    setState(() => _suivre = true);
                    _animateCameraTo(_pos!, 17);
                  },
                ),
              ),
      ),
    );
  }
}

/// Bandeau discret affiché à l'approche d'un repère : photo et description
/// courtes, sans animation continue.
class _BandeauRepere extends StatelessWidget {
  const _BandeauRepere({required this.waypoint});

  final RouteWaypoint waypoint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox(
                width: 56,
                height: 56,
                child: waypoint.photoUrl != null
                    ? Image.network(
                        waypoint.photoUrl!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: scheme.surfaceContainerHighest,
                            alignment: Alignment.center,
                            child: const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.photo_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : Container(
                        color: scheme.surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.place_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Repère proche',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    waypoint.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (waypoint.description != null &&
                      waypoint.description!.isNotEmpty)
                    Text(
                      waypoint.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
