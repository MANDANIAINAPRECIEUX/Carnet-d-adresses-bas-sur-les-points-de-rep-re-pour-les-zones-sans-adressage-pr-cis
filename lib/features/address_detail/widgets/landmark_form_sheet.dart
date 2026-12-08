import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/app_haptics.dart';
import '../../../core/photo_picker_service.dart';
import '../../../core/photo_storage.dart';
import '../../../core/supabase_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/landmark.dart';
import '../../../ui/app_button.dart';
import '../../../ui/app_feedback.dart';
import '../../../widgets/position_picker_map.dart';

/// Ouvre un formulaire en bas d'écran pour créer ou modifier un repère.
/// Retourne true si l'enregistrement a réussi.
///
/// [nextPositionOrder] est utilisé uniquement en création : il place le
/// nouveau repère à la bonne place dans l'ordre du trajet.
/// [addressPosition] sert à centrer le sélecteur de carte et à signaler un
/// repère très éloigné de l'adresse. [onSave], fourni par les tests, remplace
/// l'écriture Supabase.
Future<bool?> showLandmarkFormSheet(
  BuildContext context, {
  required String addressId,
  Landmark? existing,
  int? nextPositionOrder,
  LatLng? addressPosition,
  Future<bool> Function(Landmark landmark)? onSave,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _LandmarkFormSheet(
      addressId: addressId,
      existing: existing,
      nextPositionOrder: nextPositionOrder,
      addressPosition: addressPosition,
      onSave: onSave,
    ),
  );
}

class _LandmarkFormSheet extends StatefulWidget {
  final String addressId;
  final Landmark? existing;
  final int? nextPositionOrder;
  final LatLng? addressPosition;
  final Future<bool> Function(Landmark landmark)? onSave;

  const _LandmarkFormSheet({
    required this.addressId,
    this.existing,
    this.nextPositionOrder,
    this.addressPosition,
    this.onSave,
  });

  @override
  State<_LandmarkFormSheet> createState() => _LandmarkFormSheetState();
}

class _LandmarkFormSheetState extends State<_LandmarkFormSheet> {
  static const _dist = Distance();
  static const _seuilEloignement = 5000.0;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String? _existingPhotoUrl;
  String? _originalPhotoUrl;
  double? _latitude;
  double? _longitude;
  double? _accuracy;
  bool _saving = false;
  bool _pickingPhoto = false;
  bool _photoSheetOpen = false;
  bool _locatingGps = false;
  bool _locationBlocked = false;
  bool _showMap = false;
  int _posRevision = 0;
  String? _positionError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _existingPhotoUrl = existing?.photoUrl;
    _originalPhotoUrl = existing?.photoUrl;
    _latitude = existing?.latitude;
    _longitude = existing?.longitude;
    _showMap = _hasPosition;
    unawaited(_recoverLostPhoto());
  }

  bool get _hasPhoto => _pickedBytes != null || _existingPhotoUrl != null;

  bool get _hasPosition => _latitude != null && _longitude != null;

  Future<void> _recoverLostPhoto() async {
    final picked = await PhotoPickerService.instance.recupererPhotoPerdue();
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted || _pickedBytes != null) return;
    setState(() {
      _pickedBytes = bytes;
      _pickedFileName = picked.name;
    });
  }

  Future<void> _openPhotoSheet() async {
    if (_pickingPhoto || _photoSheetOpen) return;
    _photoSheetOpen = true;
    PhotoAction? action;
    try {
      action = await showPhotoSourceSheet(context, hasPhoto: _hasPhoto);
    } finally {
      _photoSheetOpen = false;
    }
    if (!mounted || action == null) return;

    if (action == PhotoAction.remove) {
      setState(() {
        _pickedBytes = null;
        _pickedFileName = null;
        _existingPhotoUrl = null;
      });
      return;
    }

    setState(() => _pickingPhoto = true);
    try {
      final source = action == PhotoAction.camera
          ? PhotoSource.camera
          : PhotoSource.gallery;
      final picked = await choisirPhoto(context, source);
      if (!mounted || picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedFileName = picked.name;
      });
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<String?> _uploadPhotoIfNeeded() async {
    if (_pickedBytes == null) return _existingPhotoUrl;

    // On ignore le nom d'origine (peut contenir espaces, accents,
    // apostrophes... refusés par Supabase Storage) et on ne garde
    // que l'extension, avec un nom généré sûr et unique.
    final rawExt = (_pickedFileName != null && _pickedFileName!.contains('.'))
        ? _pickedFileName!.split('.').last.toLowerCase()
        : 'jpg';
    final ext = RegExp(r'^[a-z0-9]{1,5}$').hasMatch(rawExt) ? rawExt : 'jpg';
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = '${widget.addressId}/$fileName';

    await supabase.storage.from('photos').uploadBinary(path, _pickedBytes!);
    return supabase.storage.from('photos').getPublicUrl(path);
  }

  Future<void> _captureGps() async {
    if (_locatingGps) return;
    setState(() {
      _locatingGps = true;
      _locationBlocked = false;
      _positionError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!mounted) return;
        AppSnack.warning(context,
            'Le GPS est désactivé sur cet appareil. Activez-le et réessayez.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationBlocked = true);
        AppSnack.error(
          context,
          'L\'accès à la localisation est refusé définitivement. Vous pouvez le réactiver dans les paramètres.',
        );
        return;
      }
      if (permission == LocationPermission.denied) {
        AppSnack.warning(context, 'L\'accès à la localisation est refusé.');
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _accuracy = pos.accuracy;
        _showMap = true;
        _posRevision++;
      });
      AppHaptics.lightImpact();
      AppSnack.success(context, 'Position GPS récupérée avec succès');
    } catch (e) {
      if (mounted) AppSnack.error(context, e);
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  Future<void> _openSettingsAndRetry() async {
    await openAppSettings();
  }

  void _choisirSurCarte() {
    final centre =
        _hasPosition ? LatLng(_latitude!, _longitude!) : widget.addressPosition;
    if (centre == null) {
      AppSnack.warning(
        context,
        'Position de l\'adresse indisponible. Utilisez votre position actuelle.',
      );
      return;
    }
    AppHaptics.selectionClick();
    setState(() {
      _latitude = centre.latitude;
      _longitude = centre.longitude;
      _accuracy = null;
      _showMap = true;
      _posRevision++;
      _positionError = null;
    });
  }

  void _effacerPosition() {
    AppHaptics.selectionClick();
    setState(() {
      _latitude = null;
      _longitude = null;
      _accuracy = null;
      _showMap = false;
      _positionError = null;
    });
  }

  bool _positionEstValide() {
    if ((_latitude == null) != (_longitude == null)) {
      setState(() => _positionError =
          'La latitude et la longitude doivent être renseignées ensemble.');
      return false;
    }
    final lat = _latitude;
    final lng = _longitude;
    if (lat != null && (lat < -90 || lat > 90)) {
      setState(() =>
          _positionError = 'La latitude doit être comprise entre -90 et 90.');
      return false;
    }
    if (lng != null && (lng < -180 || lng > 180)) {
      setState(() => _positionError =
          'La longitude doit être comprise entre -180 et 180.');
      return false;
    }
    return true;
  }

  Future<bool> _confirmerEloignement() async {
    final adresse = widget.addressPosition;
    if (adresse == null || !_hasPosition) return true;
    final distance = _dist.as(
      LengthUnit.Meter,
      LatLng(_latitude!, _longitude!),
      adresse,
    );
    if (distance <= _seuilEloignement) return true;

    final continuer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.wrong_location_outlined),
        title: const Text('Repère très éloigné'),
        content:
            const Text('Ce repère est très loin de l\'adresse. Continuer ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
    return continuer == true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_positionEstValide()) return;
    setState(() => _error = null);

    if (!await _confirmerEloignement()) return;
    if (!mounted) return;

    setState(() => _saving = true);
    try {
      var landmark = Landmark(
        id: widget.existing?.id,
        addressId: widget.addressId,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        photoUrl: _existingPhotoUrl,
        latitude: _latitude,
        longitude: _longitude,
        positionOrder:
            widget.existing?.positionOrder ?? widget.nextPositionOrder ?? 0,
      );

      final onSave = widget.onSave;
      if (onSave != null) {
        final ok = await onSave(landmark);
        if (!mounted) return;
        if (ok) {
          Navigator.of(context).pop(true);
        } else {
          setState(() => _error = 'Impossible d\'enregistrer le repère.');
        }
        return;
      }

      landmark = Landmark(
        id: landmark.id,
        addressId: landmark.addressId,
        name: landmark.name,
        description: landmark.description,
        photoUrl: await _uploadPhotoIfNeeded(),
        latitude: landmark.latitude,
        longitude: landmark.longitude,
        positionOrder: landmark.positionOrder,
      );

      if (widget.existing != null) {
        await supabase
            .from('landmarks')
            .update(landmark.toInsertJson())
            .eq('id', widget.existing!.id!);

        if (_originalPhotoUrl != null &&
            _originalPhotoUrl != landmark.photoUrl) {
          await removePhotoAtUrl(_originalPhotoUrl);
        }
      } else {
        await supabase.from('landmarks').insert(landmark.toInsertJson());
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('LandmarkFormSheet._save → $e');
      if (!mounted) return;
      setState(() {
        _error = friendlyErrorMessage(
          e,
          fallback: 'Impossible d\'enregistrer le repère. Réessayez.',
        );
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = AppPalette.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing != null
                    ? 'Modifier le repère'
                    : 'Nouveau repère',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Semantics(
                image: true,
                label: _hasPhoto
                    ? 'Aperçu de la photo du repère'
                    : 'Aucune photo pour l\'instant',
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _pickedBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(_pickedBytes!, fit: BoxFit.cover),
                        )
                      : (_existingPhotoUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(_existingPhotoUrl!,
                                  fit: BoxFit.cover),
                            )
                          : Icon(
                              Icons.add_a_photo_outlined,
                              size: 40,
                              color: scheme.onSurfaceVariant,
                            )),
                ),
              ),
              const SizedBox(height: 12),
              AppButton.tonal(
                label: _hasPhoto ? 'Changer la photo' : 'Ajouter une photo',
                icon: Icons.add_a_photo_outlined,
                loading: _pickingPhoto,
                onPressed: _pickingPhoto ? null : _openPhotoSheet,
                expanded: true,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                    labelText: 'Nom *', border: OutlineInputBorder()),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nom obligatoire' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Text('Position (facultatif)', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Ajoutez une position pour afficher ce repère sur la carte et '
                'l\'utiliser comme point de passage de l\'itinéraire.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppButton.tonal(
                    label: 'Utiliser ma position actuelle',
                    icon: Icons.my_location,
                    loading: _locatingGps,
                    compact: true,
                    onPressed: _locatingGps ? null : _captureGps,
                  ),
                  AppButton.outline(
                    label: 'Choisir sur la carte',
                    icon: Icons.map_outlined,
                    compact: true,
                    onPressed: _locatingGps ? null : _choisirSurCarte,
                  ),
                ],
              ),
              if (_locationBlocked)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.settings),
                    label: const Text('Ouvrir les paramètres du téléphone'),
                    onPressed: _openSettingsAndRetry,
                  ),
                ),
              if (_hasPosition) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.my_location, size: 18, color: scheme.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        '${_latitude!.toStringAsFixed(5)}, '
                        '${_longitude!.toStringAsFixed(5)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                if (_accuracy != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      'Précision ± ${_accuracy!.round()} m',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _accuracy! > 30
                            ? palette.warningText
                            : scheme.onSurfaceVariant,
                        fontWeight: _accuracy! > 30 ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                if (_accuracy != null && _accuracy! > 30)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            size: 18, color: palette.warningText),
                        const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: Text(
                            'Précision faible (± ${_accuracy!.round()} m) : '
                            'placez-vous à l\'extérieur ou choisissez sur la carte',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.warningText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                AppButton.text(
                  label: 'Effacer la position',
                  icon: Icons.delete_outline,
                  onPressed: _saving ? null : _effacerPosition,
                ),
              ],
              if (_positionError != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: Text(
                    _positionError!,
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              if (_showMap && _hasPosition) ...[
                const SizedBox(height: AppSpacing.sm),
                PositionPickerMap(
                  key: ValueKey('repere-map-$_posRevision'),
                  initialPosition: LatLng(_latitude!, _longitude!),
                  hauteur: 200,
                  onPositionChanged: (p) => setState(() {
                    _latitude = p.latitude;
                    _longitude = p.longitude;
                    _accuracy = null;
                  }),
                ),
              ],
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: TextStyle(color: scheme.error)),
                ),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
