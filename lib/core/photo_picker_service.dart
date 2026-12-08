import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../ui/app_button.dart';
import '../ui/app_feedback.dart';
import 'app_haptics.dart';
import 'theme/app_spacing.dart';

/// Source de la photo choisie par l'utilisateur.
enum PhotoSource { camera, gallery }

/// Action choisie dans la feuille de photo partagée.
enum PhotoAction { camera, gallery, remove }

/// Accès à l'état de la permission caméra.
///
/// Cette interface permet de tester le service sans passer par les canaux de
/// plateforme de `permission_handler`.
abstract interface class PhotoPermissionGateway {
  Future<PermissionStatus> cameraStatus();
  Future<PermissionStatus> requestCamera();
  Future<bool> openSettings();
}

/// Accès au sélecteur de photo du système.
///
/// Cette interface permet de tester le service sans passer par les canaux de
/// plateforme de `image_picker`.
abstract interface class PhotoPickerGateway {
  Future<XFile?> pick(PhotoSource source);
  Future<XFile?> retrieveLost();
}

class _SystemPhotoPermissionGateway implements PhotoPermissionGateway {
  const _SystemPhotoPermissionGateway();

  @override
  Future<PermissionStatus> cameraStatus() => Permission.camera.status;

  @override
  Future<PermissionStatus> requestCamera() => Permission.camera.request();

  @override
  Future<bool> openSettings() => openAppSettings();
}

class _SystemPhotoPickerGateway implements PhotoPickerGateway {
  _SystemPhotoPickerGateway([ImagePicker? picker])
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<XFile?> pick(PhotoSource source) => _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );

  @override
  Future<XFile?> retrieveLost() async {
    // `retrieveLostData` ne concerne que l'activité Android qui a pu être
    // détruite pendant la capture. Sur les autres plateformes, il n'y a rien
    // à récupérer.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      final lost = await _picker.retrieveLostData();
      if (lost.isEmpty) return null;
      if (lost.exception != null) {
        debugPrint('PhotoPicker.retrieveLostData → ${lost.exception}');
      }
      return lost.file;
    } catch (error) {
      debugPrint('PhotoPicker.retrieveLostData → $error');
      return null;
    }
  }
}

/// Point d'entrée unique pour prendre ou choisir une photo.
///
/// La galerie n'exige aucune permission d'exécution : le sélecteur du système
/// suffit. L'appareil photo passe par une explication puis par la demande
/// système, avec une sortie de secours vers la galerie à chaque refus.
class PhotoPickerService {
  PhotoPickerService({
    PhotoPermissionGateway? permissions,
    PhotoPickerGateway? picker,
  })  : _permissions = permissions ?? const _SystemPhotoPermissionGateway(),
        _picker = picker ?? _SystemPhotoPickerGateway();

  /// Instance utilisée par [choisirPhoto]. Les tests la remplacent par une
  /// instance construite avec des passerelles factices.
  static PhotoPickerService instance = PhotoPickerService();

  final PhotoPermissionGateway _permissions;
  final PhotoPickerGateway _picker;

  /// Empêche l'ouverture de deux sélecteurs en même temps.
  bool _busy = false;

  Future<XFile?> pickPhoto(BuildContext context, PhotoSource source) async {
    if (_busy) return null;
    _busy = true;
    try {
      if (source == PhotoSource.gallery) {
        return await _pick(context, PhotoSource.gallery);
      }

      // Une capture précédente a pu survivre à la destruction de l'activité
      // Android : on la récupère avant d'en lancer une nouvelle.
      final lost = await _picker.retrieveLost();
      if (!context.mounted) return null;
      if (lost != null) return lost;

      return await _pickFromCamera(context);
    } finally {
      _busy = false;
    }
  }

  /// Récupère une photo perdue après un redémarrage d'activité Android.
  ///
  /// À appeler à l'ouverture d'un formulaire, sans afficher d'interface.
  Future<XFile?> recupererPhotoPerdue() async {
    if (_busy) return null;
    _busy = true;
    try {
      return await _picker.retrieveLost();
    } finally {
      _busy = false;
    }
  }

  Future<XFile?> _pickFromCamera(BuildContext context) async {
    PermissionStatus status;
    try {
      status = await _permissions.cameraStatus();
    } catch (error) {
      debugPrint('PhotoPickerService.cameraStatus → $error');
      if (!context.mounted) return null;
      return _proposerGalerie(
        context,
        titre: 'Appareil photo indisponible',
        message: 'Vous pouvez choisir une photo dans la galerie.',
      );
    }
    if (!context.mounted) return null;

    if (status.isGranted || status.isLimited || status.isProvisional) {
      return _pick(context, PhotoSource.camera);
    }

    if (status.isPermanentlyDenied || status.isRestricted) {
      return _demanderReglages(context);
    }

    if (status.isDenied) {
      final choix = await _afficherExplication(context);
      if (!context.mounted || choix == null) return null;
      if (choix == PhotoSource.gallery) {
        return _pick(context, PhotoSource.gallery);
      }

      PermissionStatus demande;
      try {
        demande = await _permissions.requestCamera();
      } catch (error) {
        debugPrint('PhotoPickerService.requestCamera → $error');
        if (!context.mounted) return null;
        return _proposerGalerie(
          context,
          titre: 'Appareil photo indisponible',
          message: 'Vous pouvez choisir une photo dans la galerie.',
        );
      }
      if (!context.mounted) return null;

      if (demande.isGranted || demande.isLimited || demande.isProvisional) {
        return _pick(context, PhotoSource.camera);
      }
      if (demande.isPermanentlyDenied || demande.isRestricted) {
        return _demanderReglages(context);
      }

      AppSnack.warning(context, 'Appareil photo non autorisé');
      return _proposerGalerie(
        context,
        titre: 'Appareil photo non autorisé',
        message: 'Vous pouvez choisir une photo dans la galerie.',
      );
    }

    return null;
  }

  Future<XFile?> _pick(BuildContext context, PhotoSource source) async {
    try {
      return await _picker.pick(source);
    } on PlatformException catch (error) {
      debugPrint(
        'PhotoPickerService.pick(${source.name}) → '
        '${error.code}: ${error.message}',
      );
      return _handlePickError(context, source, error);
    } catch (error) {
      debugPrint('PhotoPickerService.pick(${source.name}) → $error');
      return _handlePickError(context, source, error);
    }
  }

  Future<XFile?> _handlePickError(
    BuildContext context,
    PhotoSource source,
    Object error,
  ) async {
    if (source == PhotoSource.camera) {
      return _proposerGalerie(
        context,
        titre: 'Aucun appareil photo disponible',
        message: 'Vous pouvez choisir une photo dans la galerie.',
      );
    }

    if (context.mounted) {
      AppSnack.error(
        context,
        error,
        fallback: 'Impossible d\'ouvrir la galerie. Réessayez.',
      );
    }
    return null;
  }

  Future<PhotoSource?> _afficherExplication(BuildContext context) {
    final theme = Theme.of(context);
    return showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.photo_camera_outlined,
                size: 32,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Autoriser l\'appareil photo',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Carnet d\'adresses a besoin de l\'appareil photo pour prendre '
                'la photo de l\'adresse ou du repère. Les photos ne sont '
                'utilisées que dans l\'application.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton.primary(
                label: 'Continuer',
                icon: Icons.check,
                expanded: true,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(PhotoSource.camera),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton.outline(
                label: 'Choisir dans la galerie',
                icon: Icons.photo_library_outlined,
                expanded: true,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(PhotoSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<XFile?> _proposerGalerie(
    BuildContext context, {
    required String titre,
    required String message,
  }) async {
    if (!context.mounted) return null;
    final theme = Theme.of(context);
    final choisir = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                titre,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton.primary(
                label: 'Choisir dans la galerie',
                icon: Icons.photo_library_outlined,
                expanded: true,
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton.outline(
                label: 'Pas maintenant',
                expanded: true,
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
      ),
    );

    if (!context.mounted || choisir != true) return null;
    return _pick(context, PhotoSource.gallery);
  }

  Future<XFile?> _demanderReglages(BuildContext context) async {
    if (!context.mounted) return null;
    final choix = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.photo_camera_outlined),
        title: const Text(
          'Appareil photo désactivé',
          textAlign: TextAlign.center,
        ),
        content: const Text(
          'L\'accès à l\'appareil photo est désactivé. Vous pouvez l\'activer '
          'dans les réglages de l\'application.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        actions: [
          AppButton.primary(
            label: 'Ouvrir les réglages',
            icon: Icons.settings,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          AppButton.outline(
            label: 'Choisir dans la galerie',
            icon: Icons.photo_library_outlined,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        ],
      ),
    );

    if (!context.mounted) return null;
    if (choix == true) {
      try {
        await _permissions.openSettings();
      } catch (error) {
        debugPrint('PhotoPickerService.openSettings → $error');
      }
      // L'état est relu à la prochaine tentative : si l'utilisateur a activé
      // la permission entre-temps, l'appareil photo s'ouvrira directement.
      return null;
    }
    if (choix == false) {
      return _pick(context, PhotoSource.gallery);
    }
    return null;
  }
}

/// Ouvre la feuille partagée de choix de photo.
///
/// [hasPhoto] ajoute l'action de suppression quand une photo est déjà présente.
Future<PhotoAction?> showPhotoSourceSheet(
  BuildContext context, {
  required bool hasPhoto,
}) {
  final theme = Theme.of(context);
  void choisir(BuildContext sheetContext, PhotoAction action) {
    AppHaptics.selectionClick();
    Navigator.of(sheetContext).pop(action);
  }

  return showModalBottomSheet<PhotoAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hasPhoto ? 'Modifier la photo' : 'Ajouter une photo',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.primary(
              label: 'Prendre une photo',
              icon: Icons.photo_camera_outlined,
              expanded: true,
              onPressed: () => choisir(sheetContext, PhotoAction.camera),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.outline(
              label: 'Choisir dans la galerie',
              icon: Icons.photo_library_outlined,
              expanded: true,
              onPressed: () => choisir(sheetContext, PhotoAction.gallery),
            ),
            if (hasPhoto) ...[
              const SizedBox(height: AppSpacing.xs),
              AppButton.text(
                label: 'Supprimer la photo',
                icon: Icons.delete_outline,
                expanded: true,
                onPressed: () => choisir(sheetContext, PhotoAction.remove),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Point d'entrée unique utilisé par les formulaires.
Future<XFile?> choisirPhoto(BuildContext context, PhotoSource source) =>
    PhotoPickerService.instance.pickPhoto(context, source);

/// Extension de fichier normalisée pour le stockage Supabase.
String extensionPhoto(XFile fichier) {
  final rawExt = fichier.name.contains('.')
      ? fichier.name.split('.').last.toLowerCase()
      : 'jpg';
  return RegExp(r'^[a-z0-9]{1,5}$').hasMatch(rawExt) ? rawExt : 'jpg';
}
