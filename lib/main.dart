import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'models/alarm_model.dart';
import 'screens/home_screen.dart';
import 'screens/ring_challenge_screen.dart';
import 'services/alarm_scheduler_service.dart';
import 'services/alarm_storage_service.dart';
import 'services/synth_sound_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AlarmSchedulerService.initialize();

  Alarm.ringStream.stream.listen((alarmSettings) async {
    final alarms = await AlarmStorageService.loadAlarms();
    final matchedAlarm = alarms.firstWhere(
      (a) => AlarmSchedulerService.numericIdFrom(a.id) == alarmSettings.id,
      orElse: () => AlarmModel(
        id: alarmSettings.id.toString(),
        time: TimeOfDay.now(),
        repeatDays: <int>[],
        preset: SynthPreset.cyberPulse,
      ),
    );

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RingChallengeScreen(alarm: matchedAlarm),
      ),
    );
  });

  runApp(const ChronosAlarmApp());
}

class ChronosAlarmApp extends StatelessWidget {
  const ChronosAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00F0FF),
          surface: Color(0xFF070A0F),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
