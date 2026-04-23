import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/bootstrap/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await AppDependencies.create();
  runApp(
    ProviderScope(
      overrides: deps.overrides,
      child: const FlocMusicApp(),
    ),
  );
}
