import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_spacing.dart';
import 'carte_widget.dart';
import 'map_type_buttons.dart';

/// Carte de sélection de la position : la position retenue correspond au
/// centre de l'écran (épingle centrale). On fait glisser la carte pour
/// ajuster le point.
///
/// Composant partagé par le formulaire d'adresse et le formulaire de repère.
class PositionPickerMap extends StatefulWidget {
  const PositionPickerMap({
    super.key,
    required this.initialPosition,
    required this.onPositionChanged,
    this.hauteur = 240,
    this.texteAide = 'Faites glisser la carte pour ajuster la position',
    this.afficherCoordonnees = true,
  });

  final LatLng initialPosition;
  final ValueChanged<LatLng> onPositionChanged;
  final double hauteur;
  final String texteAide;
  final bool afficherCoordonnees;

  @override
  State<PositionPickerMap> createState() => _PositionPickerMapState();
}

class _PositionPickerMapState extends State<PositionPickerMap> {
  final MapController _controller = MapController();
  late LatLng _position = widget.initialPosition;
  bool _satellite = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onMapEvent(MapEvent event) {
    if (event is! MapEventMoveEnd) return;
    final center = event.camera.center;
    widget.onPositionChanged(center);
    setState(() => _position = center);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ClipRRect(
      borderRadius: AppRadius.cardRadius,
      child: SizedBox(
        height: widget.hauteur,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CarteWidget(
              centre: widget.initialPosition,
              zoom: 16,
              controller: _controller,
              onMapEvent: _onMapEvent,
              satellite: _satellite,
              onSatelliteChanged: (value) => setState(() => _satellite = value),
              afficherBoutonBascule: false,
            ),
            Positioned(
              top: 8,
              right: 8,
              child: MapTypeButtons(
                satellite: _satellite,
                onChanged: (value) => setState(() => _satellite = value),
              ),
            ),
            IgnorePointer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on, size: 42, color: Colors.red),
                  if (widget.afficherCoordonnees) ...[
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.inverseSurface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_position.latitude.toStringAsFixed(5)}, '
                        '${_position.longitude.toStringAsFixed(5)}',
                        style: TextStyle(
                          color: scheme.onInverseSurface,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.texteAide.isNotEmpty)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest
                            .withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.texteAide,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
