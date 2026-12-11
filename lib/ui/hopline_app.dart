import 'package:material_ui/material_ui.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/ui/home_shell.dart';
import 'package:hopline/ui/onboarding_screen.dart';
import 'package:hopline/ui/theme.dart';

class HoplineApp extends StatelessWidget {
  const HoplineApp({super.key, required this.controller});

  final MeshController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Hopline',
          theme: HoplineTheme.light(),
          darkTheme: HoplineTheme.dark(),
          debugShowCheckedModeBanner: false,
          themeMode: themeModeFromName(controller.identity?.themeMode),
          home: !controller.ready
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : controller.needsOnboarding
              ? OnboardingScreen(controller: controller)
              : HomeShell(controller: controller),
        );
      },
    );
  }
}
