import 'package:material_ui/material_ui.dart';
import 'package:hopline/session/mesh_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final MeshController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.controller.identity?.displayName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _rename() async {
    final error = await widget.controller.rename(_name.text);
    if (!mounted) {
      return;
    }
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final identity = widget.controller.identity;
    final mode = identity?.themeMode ?? 'system';
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            TextField(
              key: const Key('settings-name'),
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Display name',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(onPressed: _rename, child: const Text('Save name')),
            ),
            const SizedBox(height: 16),
            Text('Device id', style: Theme.of(context).textTheme.titleMedium),
            SelectableText(identity?.deviceId ?? ''),
            const SizedBox(height: 12),
            Text('Key fingerprint', style: Theme.of(context).textTheme.titleMedium),
            SelectableText(widget.controller.fingerprint ?? ''),
            const SizedBox(height: 16),
            Text('Theme', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'system', label: Text('System')),
                ButtonSegment(value: 'light', label: Text('Light')),
                ButtonSegment(value: 'dark', label: Text('Dark')),
              ],
              selected: {mode},
              onSelectionChanged: (next) {
                widget.controller.setThemeMode(next.first);
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Keep relaying in the background'),
              subtitle: const Text(
                'A notification stays up so Android keeps the mesh alive when the screen is off.',
              ),
              value: widget.controller.backgroundRelay,
              onChanged: (value) {
                widget.controller.setBackgroundRelay(value);
              },
            ),
            const SizedBox(height: 8),
            Text(widget.controller.radioMessage),
            const SizedBox(height: 12),
            Text(
              'Relays can see who a note is for and the path it took. They cannot read a 1:1 payload. Broadcasts can be read by anyone who received the channel key. This is not a Signal ratchet. Display names are not checked.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'Air University, Islamabad. Muhammad Afzal and teammate TBD. MIT license.',
            ),
          ],
        );
      },
    );
  }
}
