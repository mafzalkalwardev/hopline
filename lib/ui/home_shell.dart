import 'package:material_ui/material_ui.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/ui/chats_screen.dart';
import 'package:hopline/ui/hopline_mark.dart';
import 'package:hopline/ui/peers_screen.dart';
import 'package:hopline/ui/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final MeshController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      ChatsScreen(controller: widget.controller),
      PeersScreen(controller: widget.controller),
      SettingsScreen(controller: widget.controller),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            HoplineMark(size: 32),
            SizedBox(width: 10),
            Text('Hopline'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final banner = widget.controller.hardwareBanner;
          return Column(
            children: [
              if (banner != null)
                MaterialBanner(
                  content: Text(banner),
                  actions: [
                    if (!widget.controller.bluetoothOn)
                      TextButton(
                        onPressed: widget.controller.promptEnableBluetooth,
                        child: const Text('Turn on Bluetooth'),
                      ),
                    if (!widget.controller.locationOn)
                      TextButton(
                        onPressed: widget.controller.promptEnableLocation,
                        child: const Text('Turn on location'),
                      ),
                  ],
                ),
              Expanded(child: pages[_index]),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            key: Key('nav-chats'),
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum),
            label: 'Chats',
          ),
          NavigationDestination(
            key: Key('nav-mesh'),
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Mesh',
          ),
          NavigationDestination(
            key: Key('nav-settings'),
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
