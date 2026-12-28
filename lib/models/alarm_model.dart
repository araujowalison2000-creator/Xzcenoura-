import 'package:flutter/material.dart';
import '../services/synth_sound_service.dart';

enum ChallengeDifficulty {
  easy('FÁCIL (3x3 • 4 PASSOS)', 3, 4, 480),
  medium('MÉDIO (3x3 • 6 PASSOS)', 3, 6, 380),
  hard('EXTREMO (4x4 • 6 PASSOS)', 4, 6, 300);

  final String label;
  final int gridDimension;
  final int sequenceLength;
  final int flashSpeedMs;

  int get totalTiles => gridDimension * gridDimension;

  const ChallengeDifficulty(
    this.label,
    this.gridDimension,
    this.sequenceLength,
    this.flashSpeedMs,
  );
}

enum MotivationTheme {
  cyberFocus('FOCO & CLAREZA', Color(0xFF00F0FF)),
  solarDrive('ENERGIA & AÇÃO', Color(0xFFFFB800)),
  emeraldMind('DISPOSIÇÃO & PAZ', Color(0xFF00FF94));

  final String label;
  final Color accentColor;
  const MotivationTheme(this.label, this.accentColor);
}

class AlarmModel {
  String id;
  String label;
  TimeOfDay time;
  List<int> repeatDays;
  SynthPreset preset;
  String? customAudioPath;
  String? customAudioName;
  ChallengeDifficulty difficulty;
  MotivationTheme theme;
  int maxSnoozes;
  bool isEnabled;

  AlarmModel({
    required this.id,
    this.label = 'ALARME',
    required this.time,
    required this.repeatDays,
    required this.preset,
    this.customAudioPath,
    this.customAudioName,
    this.difficulty = ChallengeDifficulty.easy,
    this.theme = MotivationTheme.cyberFocus,
    this.maxSnoozes = 2,
    this.isEnabled = true,
  });

  String get displaySoundName =>
      (customAudioName != null && customAudioName!.isNotEmpty)
          ? customAudioName!.toUpperCase()
          : preset.label.toUpperCase();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'hour': time.hour,
      'minute': time.minute,
      'repeatDays': repeatDays,
      'preset': preset.name,
      'customAudioPath': customAudioPath,
      'customAudioName': customAudioName,
      'difficulty': difficulty.name,
      'theme': theme.name,
      'maxSnoozes': maxSnoozes,
      'isEnabled': isEnabled,
    };
  }

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    return AlarmModel(
      id: json['id'] as String,
      label: (json['label'] as String?)?.trim().isNotEmpty == true
          ? json['label'] as String
          : 'ALARME',
      time: TimeOfDay(
        hour: json['hour'] as int,
        minute: json['minute'] as int,
      ),
      repeatDays: List<int>.from(json['repeatDays'] ?? <int>[]),
      preset: SynthPreset.values.firstWhere(
        (e) => e.name == json['preset'],
        orElse: () => SynthPreset.cyberPulse,
      ),
      customAudioPath: json['customAudioPath'] as String?,
      customAudioName: json['customAudioName'] as String?,
      difficulty: ChallengeDifficulty.values.firstWhere(
        (e) => e.name == json['difficulty'],
        orElse: () => ChallengeDifficulty.easy,
      ),
      theme: MotivationTheme.values.firstWhere(
        (e) => e.name == json['theme'],
        orElse: () => MotivationTheme.cyberFocus,
      ),
      maxSnoozes: json['maxSnoozes'] as int? ?? 2,
      isEnabled: json['isEnabled'] as bool? ?? true,
    );
  }
}
