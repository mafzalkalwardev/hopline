import 'package:flutter_test/flutter_test.dart';
import 'package:hopline/permissions/mesh_permissions.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/storage/memory_message_store.dart';
import 'package:hopline/transport/sim_network.dart';
import 'package:hopline/ui/hopline_app.dart';

void main() {
  testWidgets('the shell shows onboarding before a name is chosen', (tester) async {
    final controller = MeshController(
      store: MemoryMessageStore(),
      transportBuilder: (id, name) => SimNetwork().open(id),
      permissions: const AllowPermissions(),
    );
    await controller.bootstrap();
    await tester.pumpWidget(HoplineApp(controller: controller));
    expect(find.text('A name for this handset'), findsOneWidget);
  });
}
