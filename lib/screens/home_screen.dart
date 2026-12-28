import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../models/alarm_model.dart';
import '../services/alarm_scheduler_service.dart';
import '../services/alarm_storage_service.dart';
import '../services/motivation_service.dart';
import '../services/permission_service.dart';
import '../services/synth_sound_service.dart';
import 'ring_challenge_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<String> _weekLabels = <String>['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
  final List<String> _quickLabels = <String>['ACORDAR', 'TRABALHO', 'ACADEMIA', 'ESTUDO'];
  List<AlarmModel> _alarms = <AlarmModel>[];
  late String _dailyInspiration;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _dailyInspiration = MotivationService.getRandomQuote(MotivationTheme.cyberFocus);
    _loadSavedAlarms();
    _countdownTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PermissionService.requestCriticalAlarmPermissions(context);
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSavedAlarms() async {
    final loaded = await AlarmStorageService.loadAlarms();
    if (mounted) setState(() => _alarms = loaded);
  }

  Future<void> _syncAndSave() async {
    await AlarmSchedulerService.saveAndSyncAll(_alarms);
    if (mounted) setState(() {});
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _openTestChallenge() async {
    final sample = _alarms.isNotEmpty
        ? _alarms.first
        : AlarmModel(
            id: 'test',
            label: 'TESTE DO SISTEMA',
            time: TimeOfDay.now(),
            repeatDays: <int>[],
            preset: SynthPreset.cyberPulse,
          );

    if (sample.customAudioPath != null) {
      await SynthSoundService.playFilePreview(sample.customAudioPath!);
    } else {
      await SynthSoundService.playPreview(sample.preset);
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RingChallengeScreen(alarm: sample, isTestMode: true),
      ),
    );
    await SynthSoundService.stop();
  }

  Future<Map<String, String>?> _pickCustomAudioFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null && result.files.single.path != null) {
      final sourceFile = File(result.files.single.path!);
      final fileName = result.files.single.name;
      final appDir = await getApplicationDocumentsDirectory();
      final savedPath =
          '${appDir.path}/custom_${DateTime.now().millisecondsSinceEpoch}_$fileName';
      await sourceFile.copy(savedPath);
      return <String, String>{'path': savedPath, 'name': fileName};
    }
    return null;
  }

  void _openAlarmEditor({AlarmModel? existing}) {
    int hour = existing?.time.hour ?? 7;
    int minute = existing?.time.minute ?? 0;
    final labelController = TextEditingController(text: existing?.label ?? 'ACORDAR');
    List<int> days = List<int>.from(existing?.repeatDays ?? <int>[1, 2, 3, 4, 5]);
    SynthPreset selectedPreset = existing?.preset ?? SynthPreset.cyberPulse;
    String? customPath = existing?.customAudioPath;
    String? customName = existing?.customAudioName;
    ChallengeDifficulty selectedDifficulty =
        existing?.difficulty ?? ChallengeDifficulty.easy;
    MotivationTheme selectedTheme = existing?.theme ?? MotivationTheme.cyberFocus;
    int selectedMaxSnoozes = existing?.maxSnoozes ?? 2;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF05070A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: Color(0xFF15202B)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final accent = selectedTheme.accentColor;
          return DraggableScrollableSheet(
            initialChildSize: 0.90,
            minChildSize: 0.6,
            maxChildSize: 0.96,
            expand: false,
            builder: (_, scrollController) => SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.of(ctx).viewInsets.bottom + 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'CONFIGURAR ALARME',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 2.5,
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 130,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildWheel(24, hour, accent, (v) => hour = v),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(':', style: TextStyle(fontSize: 38, color: accent)),
                        ),
                        _buildWheel(60, minute, accent, (v) => minute = v),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ETIQUETA / NOME DO ALARME',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white54),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: labelController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 24,
                    style: const TextStyle(fontSize: 13, letterSpacing: 1.5, color: Colors.white),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'EX: ACADEMIA, TRABALHO...',
                      hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF0A0E14),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1C2530)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _quickLabels.map((quick) {
                      return GestureDetector(
                        onTap: () => setModalState(() => labelController.text = quick),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0E14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF1C2530)),
                          ),
                          child: Text(
                            quick,
                            style: const TextStyle(fontSize: 10, letterSpacing: 1, color: Colors.white60),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'TEMA DE MOTIVAÇÃO & COR',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white54),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: MotivationTheme.values.map((t) {
                      final isSelected = selectedTheme == t;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedTheme = t),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                            alignment: Alignment.center,
                                                        decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: isSelected
                                  ? t.accentColor.withValues(alpha: 0.16)
                                  : const Color(0xFF0A0E14),
                              border: Border.all(
                                color: isSelected ? t.accentColor : const Color(0xFF1C2530),
                              ),
                            ),
                            child: Text(
                              t.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: isSelected ? t.accentColor : Colors.white60,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'REPETIÇÃO SEMANAL',
                    style: TextStyle(fontSize: 11, letterSpacing: 2, color: Colors.white54),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (idx) {
                      final active = days.contains(idx);
                      return GestureDetector(
                        onTap: () => setModalState(() {
                          active ? days.remove(idx) : days.add(idx);
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active
                                ? accent.withValues(alpha: 0.15)
                                : const Color(0xFF0A0E14),
                            border: Border.all(
                              color: active ? accent : const Color(0xFF1C2530),
                            ),
                          ),
                          child: Text(
                            _weekLabels[idx],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: active ? accent : Colors.white54,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'SOM DO ALARME (SINTETIZADOR OU MÚSICA)',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: Colors.white54),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...SynthPreset.values.map((preset) {
                        final isSelected = customPath == null && selectedPreset == preset;
                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              customPath = null;
                              customName = null;
                              selectedPreset = preset;
                            });
                            SynthSoundService.playPreview(preset);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: isSelected
                                  ? accent.withValues(alpha: 0.15)
                                  : const Color(0xFF0A0E14),
                              border: Border.all(
                                color: isSelected ? accent : const Color(0xFF1C2530),
                              ),
                            ),
                            child: Text(
                              preset.label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.2,
                                color: isSelected ? accent : Colors.white70,
                              ),
                            ),
                          ),
                        );
                      }),
                      GestureDetector(
                        onTap: () async {
                          final picked = await _pickCustomAudioFile();
                          if (picked != null) {
                            setModalState(() {
                              customPath = picked['path'];
                              customName = picked['name'];
                            });
                            await SynthSoundService.playFilePreview(customPath!);
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: customPath != null
                                ? accent.withValues(alpha: 0.15)
                                : const Color(0xFF0A0E14),
                            border: Border.all(
                              color: customPath != null ? accent : const Color(0xFF1C2530),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.library_music_rounded,
                                size: 14,
                                color: customPath != null ? accent : Colors.white70,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                customName != null
                                    ? customName!.toUpperCase()
                                    : 'ESCOLHER MÚSICA (MP3)',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.1,
                                  color: customPath != null ? accent : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'NÍVEL DO DESAFIO DE MEMÓRIA',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white54),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: ChallengeDifficulty.values.map((level) {
                      final isSelected = selectedDifficulty == level;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedDifficulty = level),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: isSelected
                                  ? accent.withValues(alpha: 0.15)
                                  : const Color(0xFF0A0E14),
                              border: Border.all(
                                color: isSelected ? accent : const Color(0xFF1C2530),
                              ),
                            ),
                            child: Text(
                              level.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                                color: isSelected ? accent : Colors.white60,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'LIMITE DE SONECAS (+5 MIN)',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white54),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List<int>.generate(4, (i) => i).map((count) {
                      final isSelected = selectedMaxSnoozes == count;
                      final label = count == 0 ? 'BLOQUEADO' : '${count}x';
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedMaxSnoozes = count),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: isSelected
                                  ? accent.withValues(alpha: 0.15)
                                  : const Color(0xFF0A0E14),
                              border: Border.all(
                                color: isSelected ? accent : const Color(0xFF1C2530),
                              ),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? accent : Colors.white60,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        await SynthSoundService.stop();
                        final finalLabel = labelController.text.trim().isEmpty
                            ? 'ALARME'
                            : labelController.text.trim().toUpperCase();

                        setState(() {
                          final newTime = TimeOfDay(hour: hour, minute: minute);
                          if (existing != null) {
                            existing.label = finalLabel;
                            existing.time = newTime;
                            existing.repeatDays = days..sort();
                            existing.preset = selectedPreset;
                            existing.customAudioPath = customPath;
                            existing.customAudioName = customName;
                            existing.difficulty = selectedDifficulty;
                            existing.theme = selectedTheme;
                            existing.maxSnoozes = selectedMaxSnoozes;
                            existing.isEnabled = true;
                          } else {
                            _alarms.add(AlarmModel(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              label: finalLabel,
                              time: newTime,
                              repeatDays: days..sort(),
                              preset: selectedPreset,
                              customAudioPath: customPath,
                              customAudioName: customName,
                              difficulty: selectedDifficulty,
                              theme: selectedTheme,
                              maxSnoozes: selectedMaxSnoozes,
                            ));
                          }
                        });
                        await _syncAndSave();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text(
                        'SALVAR ALARME',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => SynthSoundService.stop());
  }

  Widget _buildWheel(int count, int initial, Color accent, ValueChanged<int> onChanged) {
    return SizedBox(
      width: 80,
      child: CupertinoPicker(
        scrollController: FixedExtentScrollController(initialItem: initial),
        itemExtent: 50,
        diameterRatio: 1.3,
        selectionOverlay: Container(
          decoration: BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: accent, width: 1),
            ),
          ),
        ),
        onSelectedItemChanged: onChanged,
        children: List.generate(
          count,
          (i) => Center(
            child: Text(
              i.toString().padLeft(2, '0'),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w200,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final countdownText = AlarmSchedulerService.getNextAlarmCountdown(_alarms);

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CHRONOS // OS',
                    style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 3,
                      color: Color(0xFF00F0FF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openTestChallenge,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF00F0FF).withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Text(
                        'TESTAR DESAFIO',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          color: Color(0xFF00F0FF),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF00F0FF).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF00F0FF).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: Color(0xFF00F0FF), size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        countdownText,
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF00F0FF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => setState(() {
                  _dailyInspiration =
                      MotivationService.getRandomQuote(MotivationTheme.cyberFocus);
                }),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF070A0F),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF141B24)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bolt_rounded, color: Color(0xFF00F0FF), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _dailyInspiration,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white70,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _alarms.isEmpty
                    ? const Center(
                        child: Text(
                          'NENHUM ALARME ATIVO\nTOQUE EM + PARA CRIAR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 2,
                            color: Colors.white24,
                            height: 1.8,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _alarms.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, index) {
                          final alarm = _alarms[index];
                          final accent = alarm.theme.accentColor;

                          return Dismissible(
                            key: ValueKey(alarm.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            ),
                            onDismissed: (_) async {
                              alarm.isEnabled = false;
                              await AlarmSchedulerService.syncSingleAlarm(alarm);
                              setState(() => _alarms.removeAt(index));
                              await _syncAndSave();
                            },
                            child: GestureDetector(
                              onTap: () => _openAlarmEditor(existing: alarm),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF070A0F),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: alarm.isEnabled
                                        ? accent.withValues(alpha: 0.45)
                                        : const Color(0xFF141B24),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            alarm.label.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 11,
                                              letterSpacing: 2,
                                              fontWeight: FontWeight.w700,
                                              color: alarm.isEnabled
                                                  ? accent
                                                  : Colors.white24,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _formatTime(alarm.time),
                                            style: TextStyle(
                                              fontSize: 44,
                                              fontWeight: FontWeight.w200,
                                              letterSpacing: 2,
                                              color: alarm.isEnabled
                                                  ? Colors.white
                                                  : Colors.white30,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            alarm.displaySoundName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10,
                                              letterSpacing: 1.5,
                                              color: alarm.isEnabled
                                                  ? Colors.white60
                                                  : Colors.white24,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: List.generate(7, (dIdx) {
                                              final active =
                                                  alarm.repeatDays.contains(dIdx);
                                              return Padding(
                                                padding: const EdgeInsets.only(right: 6),
                                                child: Text(
                                                  _weekLabels[dIdx],
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: active
                                                        ? FontWeight.bold
                                                        : FontWeight.normal,
                                                    color: active && alarm.isEnabled
                                                        ? Colors.white
                                                        : Colors.white24,
                                                  ),
                                                ),
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: alarm.isEnabled,
                                      activeThumbColor: accent,
                                      activeTrackColor: accent.withValues(alpha: 0.25),
                                      inactiveThumbColor: Colors.white30,
                                      inactiveTrackColor: const Color(0xFF121820),
                                      onChanged: (v) async {
                                        setState(() => alarm.isEnabled = v);
                                        await _syncAndSave();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: GestureDetector(
        onTap: () => _openAlarmEditor(),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF00F0FF),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00F0FF).withValues(alpha: 0.35),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.black, size: 32),
        ),
      ),
    );
  }
}
