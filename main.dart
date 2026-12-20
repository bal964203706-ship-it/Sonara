
import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'screens/home_screen.dart';
import 'services/library_provider.dart';
import 'services/player_service.dart';
import 'services/user_data_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.sonara.app.audio',
    androidNotificationChannelName: 'Sonara playback',
    androidNotificationOngoing: true,
  );

  final user = UserDataProvider();
  await user.load();
  PlayerService.instance.attach(user);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<UserDataProvider>.value(value: user),
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider()..load(),
        ),
      ],
      child: const SonaraApp(),
    ),
  );
}

class SonaraApp extends StatelessWidget {
  const SonaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode =
        context.select<UserDataProvider, ThemeMode>((u) => u.themeMode);
    final accent = context.select<UserDataProvider, Color>((u) => u.accent);

    return MaterialApp(
      title: 'Sonara',
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: AppTheme.build(Brightness.light, accent),
      darkTheme: AppTheme.build(Brightness.dark, accent),
      home: const HomeScreen(),
    );
  }
}
