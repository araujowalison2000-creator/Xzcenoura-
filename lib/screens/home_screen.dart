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
