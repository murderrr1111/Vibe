import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/settings.dart';
import 'core/theme_builder.dart';
import 'ui/home_shell.dart';

class VibeApp extends StatelessWidget {
  const VibeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return MaterialApp(
      title: 'Vibe Player',
      debugShowCheckedModeBanner: false,
      locale: s.language == 'system' ? null : Locale(s.language),
      // en першою: для будь-якої невідомої системної мови буде англійська
      supportedLocales: const [Locale('en'), Locale('uk')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: ThemeMode.values[s.themeMode],
      theme: buildTheme(s, Brightness.light),
      darkTheme: buildTheme(s, Brightness.dark),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(s.fontScale)),
          child: child!,
        );
      },
      home: const HomeShell(),
    );
  }
}
