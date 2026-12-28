import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import 'synth_sound_service.dart';

class AlarmSchedulerService {
  static int getAlarmNativeId(String alarmId) {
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

  static Future<void> scheduleAlarm(AlarmModel alarm) async {
    final nativeId = getAlarmNativeId(alarm.id);

    if (!alarm.isEnabled) {
      await Alarm.stop(nativeId);
      return;
    }

    String audioPath;
    if (alarm.customAudioPath != null &&
        alarm.customAudioPath!.isNotEmpty &&
        File(alarm.customAudioPath!).existsSync()) {
      audioPath = alarm.customAudioPath!;
    } else {
      audioPath = await SynthSoundService.ensurePresetFile(alarm.preset);
    }

    final triggerTime = computeNextTrigger(alarm);

    final settings = AlarmSettings(
      id: nativeId,
      dateTime: triggerTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      volume: 1.0,
      fadeDuration: 2.0,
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

  static Future<void> scheduleSnooze(AlarmModel alarm, {int minutes = 5}) async {
    final nativeId = getAlarmNativeId(alarm.id);
    String audioPath;
    if (alarm.customAudioPath != null &&
        alarm.customAudioPath!.isNotEmpty &&
        File(alarm.customAudioPath!).existsSync()) {
      audioPath = alarm.customAudioPath!;
    } else {
      audioPath = await SynthSoundService.ensurePresetFile(alarm.preset);
    }

    final snoozeTime = DateTime.now().add(Duration(minutes: minutes));

    final settings = AlarmSettings(
      id: nativeId,
      dateTime: snoozeTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      volume: 1.0,
      fadeDuration: 1.0,
      androidFullScreenIntent: true,
      notificationSettings: NotificationSettings(
        title: 'SONECA • ${alarm.label.toUpperCase()}',
        body: 'Hora de acordar! Complete o desafio.',
        stopButton: 'ABRIR DESAFIO',
      ),
    );

    await Alarm.set(alarmSettings: settings);
  }

  static Future<void> cancelAlarm(AlarmModel alarm) async {
    final nativeId = getAlarmNativeId(alarm.id);
    await Alarm.stop(nativeId);
  }

  static Future<void> syncAllAlarms(List<AlarmModel> alarms) async {
    for (final alarm in alarms) {
      if (alarm.isEnabled) {
        await scheduleAlarm(alarm);
      } else {
        await cancelAlarm(alarm);
      }
    }
  }
}
