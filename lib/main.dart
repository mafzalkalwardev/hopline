import 'package:material_ui/material_ui.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/storage/sqlite_message_store.dart';
import 'package:hopline/transport/default_transport.dart';
import 'package:hopline/ui/hopline_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await SqliteMessageStore.openDefault();
  final controller = MeshController(
    store: store,
    transportBuilder: defaultTransport,
  );
  await controller.bootstrap();
  runApp(HoplineApp(controller: controller));
}
