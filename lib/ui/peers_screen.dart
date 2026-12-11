import 'package:material_ui/material_ui.dart';
import 'package:hopline/domain/peer.dart';
import 'package:hopline/protocol/limits.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/ui/chat_screen.dart';
import 'package:hopline/ui/safety_sheet.dart';
import 'package:hopline/ui/theme.dart';

class PeersScreen extends StatelessWidget {
  const PeersScreen({super.key, required this.controller});

  final MeshController controller;

  @override
  Widget build(BuildContext context) {
    final duration = hopMotion(context, const Duration(milliseconds: 300));
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final peers = controller.peers;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Mesh',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(controller.radioMessage),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: peers.isEmpty
                  ? const Center(child: Text('No phones have announced yet.'))
                  : TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: duration,
                      builder: (context, value, child) =>
                          Opacity(opacity: value, child: child),
                      child: ListView.separated(
                        itemCount: peers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final peer = peers[index];
                          return _PeerTile(
                            controller: controller,
                            peer: peer,
                            onMessage: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ChatScreen(
                                    controller: controller,
                                    chatId: ProtocolLimits.dmChat(
                                      peer.deviceId,
                                    ),
                                    title: peer.displayName,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PeerTile extends StatelessWidget {
  const _PeerTile({
    required this.controller,
    required this.peer,
    required this.onMessage,
  });

  final MeshController controller;
  final PeerRecord peer;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final label = switch (peer.link) {
      PeerLink.direct => 'Direct',
      PeerLink.relayed => 'Relayed · ${peer.hops} hops',
      PeerLink.lost => 'Lost',
    };
    return ListTile(
      key: Key('peer-${peer.deviceId}'),
      minTileHeight: 64,
      leading: Icon(
        Icons.circle,
        color: peer.link == PeerLink.direct
            ? HoplineColors.amber
            : Theme.of(context).colorScheme.outline,
        size: 14,
      ),
      title: Text(peer.displayName),
      subtitle: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('safety-${peer.deviceId}'),
            tooltip: 'Safety number',
            visualDensity: VisualDensity.compact,
            onPressed: peer.publicKey == null
                ? null
                : () => showSafetyNumber(
                    context,
                    controller.safetyNumberFor(peer.deviceId),
                  ),
            icon: const Icon(Icons.verified_user_outlined),
          ),
          IconButton(
            tooltip: 'Message',
            visualDensity: VisualDensity.compact,
            onPressed: peer.publicKey == null ? null : onMessage,
            icon: const Icon(Icons.chat_bubble_outline),
          ),
        ],
      ),
    );
  }
}
