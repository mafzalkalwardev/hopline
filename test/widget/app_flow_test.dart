import 'package:flutter_test/flutter_test.dart';
import 'package:hopline/permissions/mesh_permissions.dart';
import 'package:hopline/protocol/limits.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/storage/memory_message_store.dart';
import 'package:hopline/transport/sim_network.dart';
import 'package:hopline/ui/hopline_app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('onboarding, broadcast, mesh, and dark theme', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final network = SimNetwork();
    final ada = _controller(network);
    await ada.bootstrap();
    await tester.pumpWidget(HoplineApp(controller: ada));
    await tester.pumpAndSettle();

    expect(find.text('Notes that hop when the uplink is down'), findsOneWidget);
    expect(find.text('A name for this handset'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('onboarding-continue')));
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a display name.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('display-name-field')), 'Ada');
    await tester.tap(find.byKey(const Key('onboarding-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Broadcast'), findsOneWidget);

    final bea = _controller(network);
    await bea.bootstrap();
    expect(await bea.onboard('Bea'), isNull);
    network.link(ada.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, bea]);
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const Key('chat-${ProtocolLimits.broadcastChat}')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('chat-input')), 'lab door');
    await tester.tap(find.byKey(const Key('chat-send')));
    await _quiet([ada, bea]);
    await tester.pumpAndSettle();
    expect(find.text('lab door'), findsOneWidget);
    expect(
      bea.messages.where((message) => message.text == 'lab door'),
      isNotEmpty,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-mesh')));
    await tester.pumpAndSettle();
    expect(find.text('Bea'), findsWidgets);
    expect(find.text('Direct'), findsWidgets);

    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Key fingerprint'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Key fingerprint'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(ada.identity!.themeMode, 'dark');
  });

  testWidgets('layouts at 320, 768, 1024, and 1440 do not overflow', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final network = SimNetwork();
    final ada = _controller(network);
    await ada.bootstrap();
    expect(await ada.onboard('Ada'), isNull);
    final bea = _controller(network);
    await bea.bootstrap();
    expect(await bea.onboard('Bea'), isNull);
    network.link(ada.identity!.deviceId, bea.identity!.deviceId);
    await _quiet([ada, bea]);

    const widths = [320.0, 768.0, 1024.0, 1440.0];
    for (final width in widths) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(HoplineApp(controller: ada));
      await tester.pumpAndSettle();
      expect(find.text('Broadcast'), findsOneWidget, reason: 'chats at $width');
      await tester.tap(find.byKey(const Key('nav-mesh')));
      await tester.pumpAndSettle();
      expect(find.text('Mesh'), findsWidgets, reason: 'mesh at $width');
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(
        find.text('Device id'),
        findsOneWidget,
        reason: 'settings at $width',
      );
      await tester.tap(find.byKey(const Key('nav-chats')));
      await tester.pumpAndSettle();
    }
  });
}

MeshController _controller(SimNetwork network) {
  return MeshController(
    store: MemoryMessageStore(),
    transportBuilder: (id, name) => network.open(id),
    permissions: const AllowPermissions(),
  );
}

Future<void> _quiet(List<MeshController> nodes) async {
  for (var round = 0; round < 12; round++) {
    for (final node in nodes) {
      await node.settle();
    }
  }
}
