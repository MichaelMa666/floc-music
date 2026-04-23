import 'package:flutter/material.dart';

import 'features/shell/home_shell.dart';

class FlocMusicApp extends StatelessWidget {
  const FlocMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Floc Music',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}
