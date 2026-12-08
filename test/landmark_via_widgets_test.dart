import 'package:carnet_adresses_repere/core/app_haptics.dart';
import 'package:carnet_adresses_repere/core/photo_picker_service.dart';
import 'package:carnet_adresses_repere/features/address_detail/widgets/landmark_form_sheet.dart';
import 'package:carnet_adresses_repere/features/address_detail/widgets/trajet_widgets.dart';
import 'package:carnet_adresses_repere/models/landmark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

/// Sélecteur de photo inerte : le formulaire de repère ne doit jamais ouvrir
/// de canal de plateforme pendant les tests.
class _FakePicker implements PhotoPickerGateway {
  @override
  Future<XFile?> pick(PhotoSource source) async => null;

  @override
  Future<XFile?> retrieveLost() async => null;
}

class _FormHost extends StatelessWidget {
  const _FormHost({
    required this.onSave,
    this.existing,
  });

  final Future<bool> Function(Landmark landmark) onSave;
  final Landmark? existing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          key: const Key('ouvrir'),
          onPressed: () => showLandmarkFormSheet(
            context,
            addressId: 'adresse-1',
            existing: existing,
            onSave: onSave,
          ),
          child: const Text('Ouvrir'),
        ),
      ),
    );
  }
}

Future<void> _ouvrirFormulaire(
  WidgetTester tester, {
  Landmark? existing,
  required Future<bool> Function(Landmark) onSave,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: _FormHost(existing: existing, onSave: onSave),
    ),
  );
  await tester.tap(find.byKey(const Key('ouvrir')));
  await tester.pumpAndSettle();
}

Landmark _repere({double? lat, double? lng}) => Landmark(
      id: 'r1',
      addressId: 'adresse-1',
      name: 'Boulangerie',
      latitude: lat,
      longitude: lng,
      positionOrder: 1,
    );

void main() {
  setUp(() {
    AppHaptics.enabled = false;
    PhotoPickerService.instance = PhotoPickerService(picker: _FakePicker());
  });

  tearDown(() {
    AppHaptics.enabled = true;
    PhotoPickerService.instance = PhotoPickerService();
  });

  testWidgets('un repère sans position reste valide et s’enregistre',
      (tester) async {
    Landmark? enregistre;
    await _ouvrirFormulaire(
      tester,
      onSave: (landmark) async {
        enregistre = landmark;
        return true;
      },
    );

    expect(find.text('Nouveau repère'), findsOneWidget);
    expect(find.text('Position (facultatif)'), findsOneWidget);
    expect(find.text('Effacer la position'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, 'Boulangerie');
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(enregistre, isNotNull);
    expect(enregistre!.name, 'Boulangerie');
    expect(enregistre!.latitude, isNull);
    expect(enregistre!.longitude, isNull);
    // Le formulaire s'est fermé après un enregistrement réussi.
    expect(find.text('Enregistrer'), findsNothing);
  });

  testWidgets('« Effacer la position » retire latitude et longitude',
      (tester) async {
    Landmark? enregistre;
    await _ouvrirFormulaire(
      tester,
      existing: _repere(lat: 48.85661, lng: 2.35222),
      onSave: (landmark) async {
        enregistre = landmark;
        return true;
      },
    );

    expect(find.text('Effacer la position'), findsOneWidget);
    expect(find.text('48.85661, 2.35222'), findsWidgets);

    await tester.ensureVisible(find.text('Effacer la position'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Effacer la position'));
    await tester.pumpAndSettle();

    expect(find.text('Effacer la position'), findsNothing);
    expect(find.text('48.85661, 2.35222'), findsNothing);

    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(enregistre, isNotNull);
    expect(enregistre!.latitude, isNull);
    expect(enregistre!.longitude, isNull);
  });

  testWidgets(
      'la bascule « Passer par les repères » n’apparaît qu’avec un '
      'repère positionné', (tester) async {
    Future<void> pomper(List<Landmark> landmarks) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: TrajetBoutons(
                destination: const LatLng(48.88, 2.38),
                nom: 'Destination',
                addressId: 'adresse-1',
                landmarks: landmarks,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pomper([
      _repere(),
      Landmark(
        id: 'r2',
        addressId: 'adresse-1',
        name: 'Sans position',
        positionOrder: 2,
      ),
    ]);
    expect(find.text('Passer par les repères'), findsNothing);
    expect(find.text('Itinéraire'), findsOneWidget);

    await pomper([_repere(lat: 48.86, lng: 2.35)]);
    expect(find.text('Passer par les repères'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.text("1 repère sans position n'est pas utilisé"), findsNothing);

    await pomper([
      _repere(lat: 48.86, lng: 2.35),
      Landmark(
        id: 'r2',
        addressId: 'adresse-1',
        name: 'Sans position',
        positionOrder: 2,
      ),
    ]);
    expect(find.text('Passer par les repères'), findsOneWidget);
    expect(
        find.text("1 repère sans position n'est pas utilisé"), findsOneWidget);
  });
}
