import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/app_haptics.dart';
import '../../../core/navigation_launcher.dart';
import '../../../core/route_service.dart' hide RouteStep;
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/landmark.dart';
import '../../../ui/app_button.dart';
import '../../../ui/app_feedback.dart';
import '../../../ui/pressable_scale.dart';
import '../../../widgets/carte_widget.dart';
import '../../../widgets/map_marker.dart';
import '../../../widgets/map_type_buttons.dart';
import '../../navigation/navigation_screen.dart';

/// Choix « Passer par les repères » mémorisé le temps de la session, par
/// adresse (ou, à défaut, par coordonnées de destination).
final Map<String, bool> _viaActifSession = {};

/// Boutons de trajet communs au détail d'une adresse et au lien partagé.
///
/// Au repos, les boutons sont transparents. Un bouton ne se colore que
/// lorsque son action est active.
/// La position GPS n'est demandée qu'au clic sur « Itinéraire ».
class TrajetBoutons extends StatefulWidget {
  const TrajetBoutons({
    super.key,
    required this.destination,
    required this.nom,
    this.landmarks = const [],
    this.addressId,
    this.afficherNaviguer = true,
    this.onRouteChanged,
    this.protegerCapture = false,
  });

  final LatLng destination;
  final String nom;
  final List<Landmark> landmarks;
  final String? addressId;
  final bool afficherNaviguer;
  final ValueChanged<RouteResult?>? onRouteChanged;

  /// Propage la protection de l'adresse privée à l'écran de guidage.
  final bool protegerCapture;

  @override
  State<TrajetBoutons> createState() => _TrajetBoutonsState();
}

class _TrajetBoutonsState extends State<TrajetBoutons> {
  bool _routeLoading = false;
  bool _guidageOuvert = false;
  bool _externeEnCours = false;
  RouteResult? _route;
  RouteResult? _routeDirecte;
  RouteResult? _routeVia;
  RepereViaSelection? _selection;
  LatLng? _depart;
  bool _viaActif = false;

  bool get _aDesReperesPositionnes =>
      widget.landmarks.any((l) => l.latitude != null && l.longitude != null);

  String get _cleSession =>
      widget.addressId ??
      '${widget.destination.latitude},${widget.destination.longitude}';

  @override
  void initState() {
    super.initState();
    _viaActif = _viaActifSession[_cleSession] ?? false;
  }

  Future<LatLng?> _positionActuelle() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) {
        AppSnack.warning(
            context, 'Activez le GPS pour calculer un itinéraire.');
      }
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        AppSnack.warning(
          context,
          'Autorisez la localisation pour calculer un itinéraire.',
        );
      }
      return null;
    }

    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      if (mounted) {
        AppSnack.warning(context, 'Impossible de récupérer votre position.');
      }
      return null;
    }
  }

  Future<void> _calculerItineraire() async {
    if (_routeLoading) return;

    // 2e appui : on masque l'itinéraire.
    if (_route != null) {
      AppHaptics.lightImpact();
      setState(() {
        _route = null;
        _routeDirecte = null;
        _routeVia = null;
        _selection = null;
      });
      widget.onRouteChanged?.call(null);
      return;
    }

    setState(() => _routeLoading = true);
    try {
      final from = await _positionActuelle();
      if (from == null) return;
      _depart = from;
      await _calculerDepuis(from);
    } catch (e) {
      if (mounted) AppSnack.error(context, e);
    } finally {
      if (mounted) setState(() => _routeLoading = false);
    }
  }

  Future<void> _calculerDepuis(LatLng from) async {
    final utiliserVia = _viaActif && _aDesReperesPositionnes;
    RepereViaSelection? selection;
    var viaWaypoints = const <RouteWaypoint>[];

    if (utiliserVia) {
      selection = selectionnerRepereVia(
        landmarks: widget.landmarks,
        positionUtilisateur: from,
        destination: widget.destination,
      );
      viaWaypoints = selection.via;
    }

    final resultats = await Future.wait<RouteResult?>([
      RouteService.getRoute(from, widget.destination),
      if (viaWaypoints.isEmpty)
        Future<RouteResult?>.value(null)
      else
        RouteService.getRouteVia(from, viaWaypoints, widget.destination),
    ]);
    if (!mounted) return;

    final directe = resultats[0];
    final via = resultats[1];

    if (directe == null && via == null) {
      setState(() => _selection = selection);
      AppSnack.warning(
        context,
        'Aucun itinéraire trouvé. Utilisez le bouton Naviguer.',
      );
      return;
    }

    final active = via ?? directe;
    AppHaptics.lightImpact();
    setState(() {
      _selection = selection;
      _routeDirecte = directe;
      _routeVia = via;
      _route = active;
    });
    widget.onRouteChanged?.call(active);

    if (utiliserVia && viaWaypoints.isNotEmpty && via == null) {
      AppSnack.warning(
        context,
        'Aucun itinéraire par les repères. Le trajet direct est affiché.',
      );
    }
  }

  Future<void> _basculerVia(bool value) async {
    if (_routeLoading) return;
    AppHaptics.selectionClick();
    setState(() {
      _viaActif = value;
      _viaActifSession[_cleSession] = value;
    });

    final depart = _depart;
    if (_route != null && depart != null) {
      setState(() => _routeLoading = true);
      try {
        await _calculerDepuis(depart);
      } finally {
        if (mounted) setState(() => _routeLoading = false);
      }
    }
  }

  void _choisirRoute(RouteResult? route) {
    if (route == null) return;
    AppHaptics.selectionClick();
    setState(() => _route = route);
    widget.onRouteChanged?.call(route);
  }

  List<RouteWaypoint> _viaPourNavigation() {
    if (!_viaActif || !_aDesReperesPositionnes) {
      return const <RouteWaypoint>[];
    }
    final positionnes = widget.landmarks
        .where((l) => l.latitude != null && l.longitude != null)
        .toList()
      ..sort((a, b) => a.positionOrder.compareTo(b.positionOrder));
    return positionnes.map(RouteWaypoint.fromLandmark).toList();
  }

  List<RouteWaypoint> _viaCourante() {
    final selection = _selection;
    if (selection != null && selection.via.isNotEmpty) return selection.via;
    return _viaPourNavigation();
  }

  Future<void> _ouvrirGuidage() async {
    AppHaptics.lightImpact();
    setState(() => _guidageOuvert = true);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NavigationScreen(
          destination: widget.destination,
          nom: widget.nom,
          protegerCapture: widget.protegerCapture,
          via: _viaPourNavigation(),
        ),
      ),
    );
    // Retour dans l'écran d'adresse : le bouton redevient transparent.
    if (mounted) setState(() => _guidageOuvert = false);
  }

  Future<void> _naviguerExterne() async {
    AppHaptics.lightImpact();
    setState(() => _externeEnCours = true);
    final waypoints = _viaActif && _aDesReperesPositionnes
        ? _viaCourante().take(9).map((w) => w.position).toList()
        : const <LatLng>[];
    final ok = await ouvrirNavigation(
      widget.destination,
      origin: _depart,
      waypoints: waypoints,
    );
    if (!mounted) return;
    setState(() => _externeEnCours = false);
    if (!ok) {
      AppSnack.warning(context, "Impossible d'ouvrir Google Maps.");
    }
  }

  String _compteReperes(int n) => n > 1 ? '$n repères' : '$n repère';

  String _sansPositionTexte(int n) => n > 1
      ? '$n repères sans position ne sont pas utilisés'
      : '1 repère sans position n\'est pas utilisé';

  Widget _avertissement(
    BuildContext context,
    String message, {
    Widget? action,
  }) {
    final palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: palette.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded,
              size: 20, color: palette.warningText),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: palette.warningText),
                ),
                if (action != null) action,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneComparaison(
    BuildContext context, {
    required String label,
    required RouteResult route,
    required bool actif,
    VoidCallback? onChoisir,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          actif ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 16,
          color: actif ? scheme.primary : scheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            '$label : ${route.distanceText} • ${route.durationText}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: actif ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: actif ? FontWeight.w600 : null,
                ),
          ),
        ),
        if (!actif && onChoisir != null)
          AppButton.text(
            label: 'Afficher',
            compact: true,
            onPressed: onChoisir,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final comparaisonDisponible = _routeDirecte != null &&
        _routeVia != null &&
        _routeVia!.passeParDesReperes;
    final trajetViaTropLong = comparaisonDisponible &&
        _routeDirecte!.distanceMeters > 0 &&
        _routeVia!.distanceMeters > _routeDirecte!.distanceMeters * 2.5;
    final reperesLoin = _routeVia?.via.where((v) => v.loinDeLaRoute).toList() ??
        const <RouteTraversedWaypoint>[];
    final sansPosition = _selection?.sansPosition ??
        widget.landmarks
            .where((l) => l.latitude == null || l.longitude == null)
            .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _TrajetBouton(
                label: 'Itinéraire',
                icon: Icons.alt_route,
                active: _route != null || _routeLoading,
                loading: _routeLoading,
                onPressed: _calculerItineraire,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _TrajetBouton(
                label: 'Guidage',
                icon: Icons.navigation,
                active: _guidageOuvert,
                onPressed: _ouvrirGuidage,
              ),
            ),
            if (widget.afficherNaviguer) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _TrajetBouton(
                  label: 'Naviguer',
                  icon: Icons.map_outlined,
                  active: _externeEnCours,
                  onPressed: _naviguerExterne,
                ),
              ),
            ],
          ],
        ),
        if (_aDesReperesPositionnes)
          SwitchListTile(
            value: _viaActif,
            onChanged: _routeLoading ? null : _basculerVia,
            contentPadding: EdgeInsets.zero,
            dense: true,
            secondary: Icon(Icons.alt_route, color: scheme.primary),
            title: const Text('Passer par les repères'),
            subtitle: const Text(
              'Utiliser les repères positionnés comme points de passage',
            ),
          ),
        if (_aDesReperesPositionnes && sansPosition > 0)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              _sansPositionTexte(sansPosition),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        if (_route != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              children: [
                Icon(Icons.route, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  '${_route!.distanceText} • ${_route!.durationText}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (_route!.passeParDesReperes)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                'Via ${_compteReperes(_route!.via.length)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (_viaActif && (_selection?.tronques ?? 0) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${_selection!.tronques} repères ignorés pour limiter le '
                'trajet à ${RouteService.maxVia} points de passage.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (_viaActif &&
              _selection != null &&
              _selection!.via.isEmpty &&
              sansPosition < widget.landmarks.length)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Aucun repère positionné n\'est utilisable sur ce trajet.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (comparaisonDisponible) ...[
            const SizedBox(height: AppSpacing.xs),
            _ligneComparaison(
              context,
              label: 'Trajet direct',
              route: _routeDirecte!,
              actif: identical(_route, _routeDirecte),
              onChoisir: () => _choisirRoute(_routeDirecte),
            ),
            _ligneComparaison(
              context,
              label: 'Via les repères',
              route: _routeVia!,
              actif: identical(_route, _routeVia),
              onChoisir: () => _choisirRoute(_routeVia),
            ),
          ],
          if (trajetViaTropLong)
            _avertissement(
              context,
              'Le trajet par les repères est beaucoup plus long '
              '(${_routeVia!.distanceText} au lieu de '
              '${_routeDirecte!.distanceText}).',
              action: AppButton.text(
                label: identical(_route, _routeDirecte)
                    ? 'Afficher le trajet par les repères'
                    : 'Utiliser le trajet direct',
                compact: true,
                onPressed: () => _choisirRoute(
                  identical(_route, _routeDirecte) ? _routeVia : _routeDirecte,
                ),
              ),
            ),
          for (final repere in reperesLoin)
            _avertissement(
              context,
              'Le repère ${repere.waypoint.nom} est éloigné d\'une route : '
              'le tracé peut être approximatif.',
            ),
          if (_viaActif &&
              _routeVia == null &&
              _routeDirecte != null &&
              (_selection?.via.isNotEmpty ?? false))
            _avertissement(
              context,
              'Aucun itinéraire par les repères. Le trajet direct est affiché.',
            ),
        ],
      ],
    );
  }
}

/// Bouton de trajet : transparent avec contour au repos, coloré quand actif.
class _TrajetBouton extends StatelessWidget {
  const _TrajetBouton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.active = false,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final Color fond = active ? scheme.primaryContainer : Colors.transparent;
    final Color texte = active ? scheme.onPrimaryContainer : scheme.onSurface;
    final Color bordure = active ? scheme.primary : scheme.outlineVariant;

    final radius = BorderRadius.circular(AppRadius.sm);

    return Semantics(
      button: true,
      enabled: !loading,
      label: label,
      child: PressableScale(
        enabled: !loading,
        child: AnimatedContainer(
          duration: AppMotion.duree(context, AppMotion.normal),
          curve: AppMotion.etat,
          decoration: BoxDecoration(
            color: fond,
            borderRadius: radius,
            border: Border.all(color: bordure, width: active ? 1.5 : 1),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: loading ? null : onPressed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Hauteur fixe : le bouton ne change pas de taille au
                      // chargement.
                      SizedBox(
                        height: 24,
                        width: 24,
                        child: loading
                            ? Padding(
                                padding: const EdgeInsets.all(2),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: texte,
                                ),
                              )
                            : Icon(icon, size: 22, color: texte),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: texte,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte de l'adresse avec ses repères, la bascule plan/satellite et les
/// boutons de trajet. Utilisée par le détail d'adresse et par le lien partagé.
class TrajetSection extends StatefulWidget {
  const TrajetSection({
    super.key,
    required this.destination,
    required this.nom,
    this.landmarks = const [],
    this.addressId,
    this.onLandmarkTap,
    this.markerIcon = Icons.location_on,
    this.markerColor = AppColors.error,
    this.hauteurCarte = 220,
    this.protegerCapture = false,
  });

  final LatLng destination;
  final String nom;
  final List<Landmark> landmarks;
  final String? addressId;
  final ValueChanged<Landmark>? onLandmarkTap;
  final IconData markerIcon;
  final Color markerColor;
  final double hauteurCarte;
  final bool protegerCapture;

  @override
  State<TrajetSection> createState() => _TrajetSectionState();
}

class _TrajetSectionState extends State<TrajetSection> {
  bool _satellite = true;
  RouteResult? _route;
  String? _selectedLandmarkId;

  Map<String, int> get _numerosReperes {
    final numeros = <String, int>{};
    final via = _route?.via ?? const <RouteTraversedWaypoint>[];
    for (var i = 0; i < via.length; i++) {
      final id = via[i].waypoint.landmarkId;
      if (id != null) numeros[id] = i + 1;
    }
    return numeros;
  }

  @override
  Widget build(BuildContext context) {
    final numeros = _numerosReperes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            height: widget.hauteurCarte,
            child: Stack(
              children: [
                CarteWidget(
                  centre: widget.destination,
                  zoom: 16,
                  satellite: _satellite,
                  onSatelliteChanged: (value) {
                    AppHaptics.selectionClick();
                    setState(() => _satellite = value);
                  },
                  afficherBoutonBascule: false,
                  polylines: _route == null
                      ? const []
                      : [
                          // Liseré blanc : la ligne reste lisible sur satellite.
                          Polyline(
                            points: _route!.points,
                            strokeWidth: 9,
                            color: Colors.white,
                          ),
                          Polyline(
                            points: _route!.points,
                            strokeWidth: 6,
                            color: AppColors.primary,
                          ),
                        ],
                  marqueurs: [
                    Marker(
                      point: widget.destination,
                      width: 44,
                      height: 44,
                      child: AppMapMarker(
                        icon: widget.markerIcon,
                        color: widget.markerColor,
                        size: 32,
                      ),
                    ),
                    ...widget.landmarks
                        .where((l) => l.latitude != null && l.longitude != null)
                        .map(
                      (l) {
                        final numero = l.id == null ? null : numeros[l.id];
                        return Marker(
                          point: LatLng(l.latitude!, l.longitude!),
                          width: 40,
                          height: 40,
                          child: AnimatedScale(
                            scale: _selectedLandmarkId == l.id ? 1.15 : 1,
                            duration: AppMotion.duree(
                              context,
                              AppMotion.normal,
                            ),
                            curve: AppMotion.etat,
                            child: GestureDetector(
                              onTap: widget.onLandmarkTap == null
                                  ? null
                                  : () {
                                      AppHaptics.selectionClick();
                                      setState(
                                        () => _selectedLandmarkId = l.id,
                                      );
                                      widget.onLandmarkTap!(l);
                                    },
                              child: numero == null
                                  ? const AppMapMarker(
                                      icon: Icons.place,
                                      color: AppColors.primary,
                                      size: 26,
                                    )
                                  : AppNumberedMapMarker(
                                      number: numero,
                                      color: AppColors.primary,
                                      size: 28,
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: MapTypeButtons(
                    satellite: _satellite,
                    onChanged: (value) => setState(() => _satellite = value),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TrajetBoutons(
          destination: widget.destination,
          nom: widget.nom,
          landmarks: widget.landmarks,
          addressId: widget.addressId,
          protegerCapture: widget.protegerCapture,
          onRouteChanged: (route) {
            if (mounted) setState(() => _route = route);
          },
        ),
      ],
    );
  }
}
