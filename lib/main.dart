import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/bootstrap/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final deps = await AppDependencies.create();
    runApp(
      ProviderScope(
        overrides: deps.overrides,
        child: const FlocMusicApp(),
      ),
    );
  } catch (e, st) {
    // Release builds don't show the red Flutter error screen, so an init
    // failure just turns into a white screen. Render the error ourselves
    // so we can see it on-device without adb.
    runApp(_BootErrorApp(error: e, stack: st));
  }
}

class _BootErrorApp extends StatelessWidget {
  final Object error;
  final StackTrace stack;
  const _BootErrorApp({required this.error, required this.stack});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '启动失败',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFF3B30),
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  '$error',
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 16),
                SelectableText(
                  '$stack',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
