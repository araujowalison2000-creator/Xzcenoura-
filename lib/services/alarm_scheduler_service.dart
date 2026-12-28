import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_model.dart';
import 'alarm_storage_service.dart';
import 'synth_sound_service.dart';

class AlarmSchedulerService {
  static const String _snoozePrefix = 'chronos_snooze_count_';

  static Future<void> initialize() async {
    await Alarm.init();
  }

  static int numericIdFrom(String alarmId) {
    return (alarmId.hashCode.abs() % 2147483000) + 1;
  }

  static DateTime computeNextTrigger(AlarmModel alarm, {DateTime? from}) {
    final now = from ?? DateTime.now();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      alarm.time.hour,
      alarm.time.minute,
    );

    if (alarm.repeatDays.isEmpty) {
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    for (int offset = 0; offset <= 7; offset++) {
      final check = candidate.add(Duration(days: offset));
      if (alarm.repeatDays.contains(check.weekday) && check.isAfter(now)) {
        return check;
      }
    }

    return candidate.add(const Duration(days: 1));
  }

  static Future<String> _resolveAudioPath(AlarmModel alarm) async {
    if (alarm.customAudioPath != null &&
        alarm.customAudioPath!.isNotEmpty &&
        File(alarm.customAudioPath!).existsSync()) {
      return alarm.customAudioPath!;
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/chronos_${alarm.preset.name}.wav');
    if (!file.existsSync()) {
      final bytes = SynthSoundService.generateWavBytes(alarm.preset);
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }

  static Future<void> syncSingleAlarm(AlarmModel alarm) async {
    final nativeId = numericIdFrom(alarm.id);

    if (!alarm.isEnabled) {
      await Alarm.stop(nativeId);
      await resetSnoozesUsed(alarm.id);
      return;
    }

    final audioPath = await _resolveAudioPath(alarm);
    final triggerTime = computeNextTrigger(alarm);

    final settings = AlarmSettings(
      id: nativeId,
      dateTime: triggerTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      volumeSettings: VolumeSettings.fade(
        volume: 1.0,
        fadeDuration: const Duration(seconds: 2),
        volumeEnforced: true,
      ),
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      notificationSettings: NotificationSettings(
        title: 'CHRONOS • ${alarm.label.toUpperCase()}',
        body: 'Toque para iniciar o desafio e despertar.',
        stopButton: 'ABRIR DESAFIO',
      ),
    );

    await Alarm.set(alarmSettings: settings);
  }

  static Future<void> saveAndSyncAll(List<AlarmModel> alarms) async {
    await AlarmStorageService.saveAlarms(alarms);
    for (final alarm in alarms) {
      await syncSingleAlarm(alarm);
    }
  }

  static Future<void> snoozeAlarm(AlarmModel alarm, {int minutes = 5}) async {
    final nativeId = numericIdFrom(alarm.id);
    await Alarm.stop(nativeId);

    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt('$_snoozePrefix${alarm.id}') ?? 0;
    await prefs.setInt('$_snoozePrefix${alarm.id}', current + 1);

    final audioPath = await _resolveAudioPath(alarm);
    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));

    final settings = AlarmSettings(
      id: nativeId,
      dateTime: snoozeTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      volumeSettings: VolumeSettings.fixed(
        volume: 1.0,
        volumeEnforced: true,
      ),
      androidFullScreenIntent: true,
      notificationSettings: NotificationSettings(
        title: 'SONECA • ${alarm.label.toUpperCase()}',
        body: 'Hora de acordar! Complete o desafio.',
        stopButton: 'ABRIR DESAFIO',
      ),
    );

    await Alarm.set(alarmSettings: settings);
  }

  static Future<void> completeAlarmChallenge(AlarmModel alarm) async {
    final nativeId = numericIdFrom(alarm.id);
    await Alarm.stop(nativeId);
    await resetSnoozesUsed(alarm.id);

    final alarms = await AlarmStorageService.loadAlarms();
    final index = alarms.indexWhere((a) => a.id == alarm.id);

    if (alarm.repeatDays.isEmpty) {
      alarm.isEnabled = false;
      if (index != -1) {
        alarms[index].isEnabled = false;
        await AlarmStorageService.saveAlarms(alarms);
      }
    } else {
      await syncSingleAlarm(alarm);
    }
  }

  static Future<int> getSnoozesUsed(String alarmId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_snoozePrefix$alarmId') ?? 0;
  }

  static Future<void> resetSnoozesUsed(String alarmId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_snoozePrefix$alarmId');
  }

  static String getNextAlarmCountdown(List<AlarmModel> alarms) {
    final enabled = alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) {
      return 'NENHUM ALARME ATIVO';
    }

    final now = DateTime.now();
    DateTime? earliest;

    for (final alarm in enabled) {
      final trigger = computeNextTrigger(alarm, from: now);
      if (earliest == null || trigger.isBefore(earliest)) {
        earliest = trigger;
      }
    }

    if (earliest == null) return 'NENHUM ALARME ATIVO';

    final diff = earliest.difference(now);
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return 'PRÓXIMO EM ${days}D ${hours}H ${minutes}M';
    } else if (hours > 0) {
      return 'PRÓXIMO EM ${hours}H ${minutes}M';
    } else if (minutes > 0) {
      return 'PRÓXIMO EM ${minutes} MIN';
    } else {
      return 'DISPARA EM MENOS DE 1 MIN';
    }
  }
}
