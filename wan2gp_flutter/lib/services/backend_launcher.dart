import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---------------------------------------------------------------------------
// BackendLauncher — manages the Python api_server.py subprocess
// ---------------------------------------------------------------------------

enum BackendState { starting, running, stopped, error }

class BackendStatus {
  final BackendState state;
  final String message;

  const BackendStatus(this.state, this.message);

  static const starting = BackendStatus(
    BackendState.starting,
    'Starting backend…',
  );
  static const running = BackendStatus(BackendState.running, 'Backend running');
  static const stopped = BackendStatus(BackendState.stopped, 'Backend stopped');
}

// ---------------------------------------------------------------------------
// Riverpod notifier
// ---------------------------------------------------------------------------

final backendLauncherProvider =
    AsyncNotifierProvider<BackendLauncher, BackendStatus>(BackendLauncher.new);

class BackendLauncher extends AsyncNotifier<BackendStatus> {
  Process? _process;

  @override
  Future<BackendStatus> build() async {
    ref.onDispose(_killProcess);
    return _launch();
  }

  Future<BackendStatus> _launch() async {
    // Resolve paths relative to the executable (works in release build)
    // and fall back to the working directory (works in `flutter run`).
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final appRoot = _findAppRoot(exeDir);

    final pythonExe = '$appRoot\\python_env\\python.exe';
    final serverScript = '$appRoot\\api_server.py';

    if (!File(pythonExe).existsSync()) {
      return BackendStatus(
        BackendState.error,
        'Python not found at $pythonExe — run setup.bat first',
      );
    }
    if (!File(serverScript).existsSync()) {
      return BackendStatus(
        BackendState.error,
        'api_server.py not found at $serverScript',
      );
    }

    state = const AsyncData(BackendStatus.starting);

    try {
      _process = await Process.start(
        pythonExe,
        [serverScript],
        workingDirectory: appRoot,
        mode: ProcessStartMode.normal,
      );

      // Drain stdout/stderr so the process doesn't block
      _process!.stdout.listen((_) {});
      _process!.stderr.listen((_) {});

      // Watch for premature exit
      unawaited(
        _process!.exitCode.then((code) {
          if (state.valueOrNull?.state == BackendState.running ||
              state.valueOrNull?.state == BackendState.starting) {
            state = AsyncData(
              BackendStatus(
                BackendState.error,
                'Backend exited unexpectedly (code $code)',
              ),
            );
          }
        }),
      );

      // Poll until the server is up (max 30 s)
      final ok = await _waitForServer(timeout: const Duration(seconds: 30));
      if (ok) {
        return BackendStatus.running;
      } else {
        return const BackendStatus(
          BackendState.error,
          'Backend did not respond in time',
        );
      }
    } catch (e) {
      return BackendStatus(BackendState.error, 'Failed to start backend: $e');
    }
  }

  /// Walk up from the executable directory to find the backend root.
  /// Checks for a `backend\` subfolder first at each level (preferred layout),
  /// then falls back to `api_server.py` directly in that directory.
  String _findAppRoot(String startDir) {
    var dir = Directory(startDir);
    for (var i = 0; i < 8; i++) {
      // Preferred: <dir>\backend\api_server.py
      final sub = '${dir.path}\\backend';
      if (File('$sub\\api_server.py').existsSync()) return sub;
      // Fallback: <dir>\api_server.py  (legacy / flat layout)
      if (File('${dir.path}\\api_server.py').existsSync()) return dir.path;
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
    // Last resort: current working directory + backend\
    final cwd = Directory.current.path;
    if (File('$cwd\\backend\\api_server.py').existsSync()) {
      return '$cwd\\backend';
    }
    return cwd;
  }

  Future<bool> _waitForServer({required Duration timeout}) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      try {
        final socket = await Socket.connect(
          '127.0.0.1',
          7860,
          timeout: const Duration(milliseconds: 500),
        );
        await socket.close();
        return true;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    return false;
  }

  void _killProcess() {
    final p = _process;
    _process = null;
    if (p != null) {
      // Kill the whole process tree so uvicorn workers are also terminated.
      Process.run('taskkill', ['/F', '/T', '/PID', p.pid.toString()]);
    }
  }

  /// Gracefully stop the backend (called on app close).
  Future<void> kill() async {
    _killProcess();
    state = const AsyncData(BackendStatus.stopped);
    // Give the OS a moment to clean up ports before Flutter exits.
    await Future.delayed(const Duration(milliseconds: 300));
  }

  /// Expose for the "restart" action if needed.
  Future<void> restart() async {
    _killProcess();
    state = const AsyncData(BackendStatus.starting);
    state = AsyncData(await _launch());
  }
}
