import 'package:material_ui/material_ui.dart';

import 'onboarding/first_run_gate.dart';
import 'shell/main_shell.dart';
import 'theme/soft_palette.dart';
import 'theme/soft_theme.dart';

class BujoApp extends StatelessWidget {
  const BujoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Seseragi',
      theme: softTheme(SoftPalette.stream),
      darkTheme: softTheme(SoftPalette.dusk),
      themeMode: ThemeMode.system,
      home: const FirstRunGate(child: MainShell()),
    );
  }
}
