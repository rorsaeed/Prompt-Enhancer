import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'screens/home_screen.dart';
import 'services/backend_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  // Intercept close so we can shut down the Python backend first.
  await windowManager.setPreventClose(true);

  const windowOptions = WindowOptions(
    size: Size(1200, 800),
    minimumSize: Size(900, 600),
    center: true,
    title: 'Wan2GP Prompt Enhancer',
  );
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  final container = ProviderContainer();
  // Kick off the backend process before the first frame.
  container.read(backendLauncherProvider);

  // Listen for window-close and cleanly kill the backend.
  windowManager.addListener(_AppCloseListener(container));

  runApp(
    UncontrolledProviderScope(container: container, child: const Wan2GPApp()),
  );
}

class _AppCloseListener extends WindowListener {
  final ProviderContainer _container;
  _AppCloseListener(this._container);

  @override
  Future<void> onWindowClose() async {
    // Kill Python backend, then let the window actually close.
    try {
      await _container.read(backendLauncherProvider.notifier).kill();
    } catch (_) {}
    await windowManager.destroy();
  }
}

class Wan2GPApp extends StatelessWidget {
  const Wan2GPApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wan2GP Prompt Enhancer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
