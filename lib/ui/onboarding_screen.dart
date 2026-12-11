import 'package:material_ui/material_ui.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/ui/hopline_mark.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final MeshController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = await widget.controller.onboard(_name.text);
    if (!mounted) {
      return;
    }
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hopline')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: HoplineMark(size: 88)),
              const SizedBox(height: 16),
              Text(
                'Notes that hop when the uplink is down',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Hopline is an offline mesh chat. Android phones pass encrypted notes and pictures over Bluetooth and Wi-Fi Direct, with no internet, no SIM, and no server.',
              ),
              const SizedBox(height: 12),
              const Text(
                '1:1 chats and one broadcast channel. Messages hop through phones in between. Pictures stay small enough to relay. A notification can keep the mesh up when the screen is off.',
              ),
              const SizedBox(height: 20),
              Text(
                'A name for this handset',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Hopline keeps the name, a device id, and a keypair on this phone. There is no account and no server.',
              ),
              const SizedBox(height: 20),
              TextField(
                key: const Key('display-name-field'),
                controller: _name,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Display name',
                  errorText: _error,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('onboarding-continue'),
                onPressed: _submit,
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
