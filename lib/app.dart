import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/tokens.dart';
import 'features/shell/home_shell.dart';

class FlocMusicApp extends StatelessWidget {
  const FlocMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ColorScheme.fromSeed(
      seedColor: kAccent,
      brightness: Brightness.light,
    ).copyWith(
      primary: kAccent,
      onPrimary: Colors.white,
      surface: kBg,
      onSurface: kTextPrimary,
      surfaceContainer: kBg,
      surfaceContainerHigh: kBg2,
      surfaceContainerHighest: kChipBg,
      onSurfaceVariant: kTextSecondary,
      outlineVariant: kHair,
      error: kDanger,
    );

    // Make Android status bar / nav bar blend with the app's white bg,
    // with dark icons so they stay legible. Android picks a system color
    // by default that clashes with our white header.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light, // iOS
        systemNavigationBarColor: kBg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: _buildApp(base),
    );
  }

  Widget _buildApp(ColorScheme base) {
    return MaterialApp(
      title: 'Floc Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: base,
        scaffoldBackgroundColor: kBg,
        dividerColor: kHair,
        dividerTheme: const DividerThemeData(
          color: kHair,
          thickness: 0.5,
          space: 0.5,
        ),
        splashFactory: NoSplash.splashFactory,
        highlightColor: kPressed,
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          foregroundColor: kTextPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: kTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.17,
          ),
          // iOS-style nav bar: leading (back button) in accent red,
          // right-side actions in text color so the gear/etc stay neutral.
          iconTheme: IconThemeData(color: kAccent),
          actionsIconTheme: IconThemeData(color: kTextPrimary),
        ),
        textTheme: const TextTheme(
          titleMedium: TextStyle(
            color: kTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.17,
          ),
          bodyLarge: TextStyle(color: kTextPrimary, fontSize: 16),
          bodyMedium: TextStyle(color: kTextPrimary, fontSize: 15),
          bodySmall: TextStyle(color: kTextSecondary, fontSize: 13),
          labelLarge: TextStyle(color: kTextPrimary, fontSize: 15),
          labelMedium: TextStyle(color: kTextSecondary, fontSize: 12),
        ),
        iconTheme: const IconThemeData(color: kTextPrimary, size: 22),
      ),
      home: const HomeShell(),
    );
  }
}
