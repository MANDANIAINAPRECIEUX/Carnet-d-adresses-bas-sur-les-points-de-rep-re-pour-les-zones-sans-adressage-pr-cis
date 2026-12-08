import 'dart:async';

import 'package:carnet_adresses_repere/core/app_haptics.dart';
import 'package:carnet_adresses_repere/core/photo_picker_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class _FakePermissions implements PhotoPermissionGateway {
  PermissionStatus status = PermissionStatus.denied;
  PermissionStatus requestResult = PermissionStatus.denied;
  int statusCalls = 0;
  int requestCalls = 0;
  int settingsCalls = 0;

  @override
  Future<PermissionStatus> cameraStatus() async {
    statusCalls++;
    return status;
  }

  @override
  Future<PermissionStatus> requestCamera() async {
    requestCalls++;
    return requestResult;
  }

  @override
  Future<bool> openSettings() async {
    settingsCalls++;
    return true;
  }
}

class _FakePicker implements PhotoPickerGateway {
  XFile? result;
  Object? error;
  PhotoSource? errorSource;
  XFile? lost;
  Completer<void>? block;
  final List<PhotoSource> calls = [];

  @override
  Future<XFile?> pick(PhotoSource source) async {
    calls.add(source);
    if (block != null) await block!.future;
    if (error != null && (errorSource == null || errorSource == source)) {
      throw error!;
    }
    return result;
  }

  @override
  Future<XFile?> retrieveLost() async => lost;
}

XFile _photo([String name = 'photo.jpg']) => XFile.fromData(
      Uint8List.fromList([1, 2, 3]),
      path: name,
      mimeType: 'image/jpeg',
    );

class _Host extends StatefulWidget {
  const _Host({required this.source});

  final PhotoSource source;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  XFile? result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          key: const Key('pick'),
          onPressed: () async {
            final picked = await choisirPhoto(context, widget.source);
            if (mounted) setState(() => result = picked);
          },
          child: const Text('Choisir'),
        ),
      ),
    );
  }
}

void main() {
  late _FakePermissions permissions;
  late _FakePicker picker;

  setUp(() {
    AppHaptics.enabled = false;
    permissions = _FakePermissions();
    picker = _FakePicker();
  });

  tearDown(() {
    AppHaptics.enabled = true;
    PhotoPickerService.instance = PhotoPickerService();
  });

  Future<void> pumpHost(WidgetTester tester, PhotoSource source) async {
    PhotoPickerService.instance = PhotoPickerService(
      permissions: permissions,
      picker: picker,
    );
    await tester.pumpWidget(MaterialApp(home: _Host(source: source)));
  }

  _HostState hostState(WidgetTester tester) =>
      tester.state<_HostState>(find.byType(_Host));

  testWidgets('accordé : l’appareil photo s’ouvre directement', (tester) async {
    permissions.status = PermissionStatus.granted;
    picker.result = _photo();
    await pumpHost(tester, PhotoSource.camera);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(permissions.statusCalls, 1);
    expect(permissions.requestCalls, 0);
    expect(picker.calls, [PhotoSource.camera]);
    expect(hostState(tester).result?.name, 'photo.jpg');
  });

  testWidgets('refusé une fois : explication, puis galerie proposée',
      (tester) async {
    permissions.status = PermissionStatus.denied;
    permissions.requestResult = PermissionStatus.denied;
    picker.result = _photo();
    await pumpHost(tester, PhotoSource.camera);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(find.text('Autoriser l\'appareil photo'), findsOneWidget);
    expect(permissions.requestCalls, 0);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(permissions.requestCalls, 1);
    expect(find.text('Appareil photo non autorisé'), findsWidgets);

    await tester.tap(find.text('Choisir dans la galerie'));
    await tester.pumpAndSettle();

    expect(picker.calls, [PhotoSource.gallery]);
    expect(hostState(tester).result?.name, 'photo.jpg');
  });

  testWidgets('refus définitif : dialogue avec « Ouvrir les réglages »',
      (tester) async {
    permissions.status = PermissionStatus.permanentlyDenied;
    await pumpHost(tester, PhotoSource.camera);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(find.text('Appareil photo désactivé'), findsOneWidget);
    expect(find.text('Ouvrir les réglages'), findsOneWidget);
    expect(find.text('Choisir dans la galerie'), findsOneWidget);

    await tester.tap(find.text('Ouvrir les réglages'));
    await tester.pumpAndSettle();

    expect(permissions.settingsCalls, 1);
    expect(permissions.requestCalls, 0);
    expect(picker.calls, isEmpty);
    expect(hostState(tester).result, isNull);
  });

  testWidgets('galerie : aucune permission demandée', (tester) async {
    picker.result = _photo();
    await pumpHost(tester, PhotoSource.gallery);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(permissions.statusCalls, 0);
    expect(permissions.requestCalls, 0);
    expect(picker.calls, [PhotoSource.gallery]);
    expect(hostState(tester).result?.name, 'photo.jpg');
  });

  testWidgets('double appui : un seul sélecteur ouvert', (tester) async {
    picker.result = _photo();
    picker.block = Completer<void>();
    await pumpHost(tester, PhotoSource.gallery);

    final context = tester.element(find.byType(Scaffold));
    final first =
        PhotoPickerService.instance.pickPhoto(context, PhotoSource.gallery);
    final second =
        PhotoPickerService.instance.pickPhoto(context, PhotoSource.gallery);

    expect(await second, isNull);
    expect(picker.calls, [PhotoSource.gallery]);

    picker.block!.complete();
    expect((await first)?.name, 'photo.jpg');
    expect(picker.calls, [PhotoSource.gallery]);
  });

  testWidgets('pas de caméra : message clair puis galerie, sans plantage',
      (tester) async {
    permissions.status = PermissionStatus.granted;
    picker.result = _photo();
    picker.error = PlatformException(code: 'no_available_camera');
    picker.errorSource = PhotoSource.camera;
    await pumpHost(tester, PhotoSource.camera);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(find.text('Aucun appareil photo disponible'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Choisir dans la galerie'));
    await tester.pumpAndSettle();

    expect(picker.calls, [PhotoSource.camera, PhotoSource.gallery]);
    expect(hostState(tester).result?.name, 'photo.jpg');
    expect(tester.takeException(), isNull);
  });

  testWidgets('récupère une photo perdue sur Android sans rouvrir la caméra',
      (tester) async {
    permissions.status = PermissionStatus.granted;
    picker.lost = _photo('perdue.jpg');
    picker.result = _photo();
    await pumpHost(tester, PhotoSource.camera);

    await tester.tap(find.byKey(const Key('pick')));
    await tester.pumpAndSettle();

    expect(picker.calls, isEmpty);
    expect(permissions.statusCalls, 0);
    expect(hostState(tester).result?.name, 'perdue.jpg');
  });
}
