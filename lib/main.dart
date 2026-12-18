import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/settings.dart';
import 'data/library_controller.dart';
import 'data/releases_controller.dart';
import 'player/player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.vibe.vibe_player.audio',
    androidNotificationChannelName: 'Vibe Player',
    androidNotificationOngoing: true,
  );

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);
  final library = LibraryController()..load();
  final releases = ReleasesController()..load();
  final player = PlayerController(library);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        ChangeNotifierProvider<LibraryController>.value(value: library),
        ChangeNotifierProvider<ReleasesController>.value(value: releases),
        ChangeNotifierProvider<PlayerController>.value(value: player),
      ],
      child: const VibeApp(),
    ),
  );
}
