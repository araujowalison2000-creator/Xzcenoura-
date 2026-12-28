import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_model.dart';

class AlarmStorageService {
  static const String _storageKey = 'chronos_saved_alarms_v2';

  static Future<void> saveAlarms(List<AlarmModel> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> encodedList =
        alarms.map((alarm) => jsonEncode(alarm.toJson())).toList();
    await prefs.setStringList(_storageKey, encodedList);
  }

  static Future<List<AlarmModel>> loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? encodedList = prefs.getStringList(_storageKey);

    if (encodedList == null || encodedList.isEmpty) {
      return <AlarmModel>[];
    }

    return encodedList
        .map((item) => AlarmModel.fromJson(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }
}
