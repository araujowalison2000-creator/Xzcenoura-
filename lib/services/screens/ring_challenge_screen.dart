import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/alarm_model.dart';
import '../services/alarm_scheduler_service.dart';
import '../services/motivation_service.dart';
import '../services/synth_sound_service.dart';

class RingChallengeScreen extends StatefulWidget {
  final AlarmModel alarm;
  final bool isTestMode;

  const RingChallengeScreen({
    super.key,
    required this.alarm,
    this.isTestMode = false,
  });

  @override
  State<RingChallengeScreen> createState() => _RingChallengeScreenState();
}

class _RingChallengeScreenState extends State<RingChallengeScreen> {
  List<int> sequence = <int>[];
  List<int> userInput = <int>[];
  int? activeTile;
  bool isShowingSequence = true;
  String statusText = 'MEMORIZE A SEQUÊNCIA';
  late String motivationalQuote;

  ChallengeDifficulty get _difficulty => widget.alarm.difficulty;
  Color get _accent => widget.alarm.theme.accentColor;

  @override
  void initState() {
    super.initState();
    motivationalQuote = MotivationService.getRandomQuote(widget.alarm.theme);
    _startNewSequence();
  }

  Future<void> _startNewSequence() async {
    if (!mounted) return;
    setState(() {
      isShowingSequence = true;
      userInput.clear();
      statusText = 'MEMORIZE (${_difficulty.sequenceLength} PASSOS)';
      sequence = List.generate(
        _difficulty.sequenceLength,
        (_) => Random().nextInt(_difficulty.totalTiles),
      );
    });

    await Future.delayed(const Duration(milliseconds: 700));

    for (final int index in sequence) {
      if (!mounted) return;
      setState(() => activeTile = index);
      await Future.delayed(Duration(milliseconds: _difficulty.flashSpeedMs));
      if (!mounted) return;
      setState(() => activeTile = null);
      await Future.delayed(const Duration(milliseconds: 200));
    }

    if (!mounted) return;
    setState(() {
      isShowingSequence = false;
      statusText = 'REPITA O PADRÃO (${userInput.length}/${sequence.length})';
    });
  }

  Future<void> _onTileTap(int index) async {
    if (isShowingSequence) return;

    setState(() {
      activeTile = index;
      userInput.add(index);
      statusText = 'REPITA O PADRÃO (${userInput.length}/${sequence.length})';
    });

    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => activeTile = null);
    });

    final int step = userInput.length - 1;
    if (userInput[step] != sequence[step]) {
      setState(() => statusText = 'FALHA! REINICIANDO PADRÃO...');
      Future.delayed(const Duration(milliseconds: 850), _startNewSequence);
      return;
    }

    if (userInput.length == sequence.length) {
      setState(() => statusText = 'DISPOSIÇÃO ATIVADA • BOM DIA!');
      if (!widget.isTestMode) {
        await AlarmSchedulerService.completeAlarmChallenge(widget.alarm);
      }
      await Future.delayed(const Duration(milliseconds: 1100));
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedTime =
        '${widget.alarm.time.hour.toString().padLeft(2, '0')}:${widget.alarm.time.minute.toString().padLeft(2, '0')}';

    final usedSnoozes = AlarmSchedulerService.getSnoozesUsed(widget.alarm.id);
    final remainingSnoozes = widget.alarm.maxSnoozes - usedSnoozes;

    return PopScope(
      canPop: widget.isTestMode,
      child: Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${widget.alarm.label.toUpperCase()} • ${widget.alarm.theme.label}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2.5,
                    color: _accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formattedTime,
                  style: const TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.w200,
                    letterSpacing: 4,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF070A0F),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _accent.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    '"$motivationalQuote"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.white70,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2,
                    color: _accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                AspectRatio(
                  aspectRatio: 1,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _difficulty.gridDimension,
                      crossAxisSpacing: _difficulty.gridDimension == 4 ? 12 : 16,
                      mainAxisSpacing: _difficulty.gridDimension == 4 ? 12 : 16,
                    ),
                    itemCount: _difficulty.totalTiles,
                    itemBuilder: (_, index) {
                      final isLit = activeTile == index;
                      return GestureDetector(
                        onTap: () => _onTileTap(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: isLit ? _accent : const Color(0xFF0A0E14),
                            borderRadius: BorderRadius.circular(
                              _difficulty.gridDimension == 4 ? 14 : 18,
                            ),
                            border: Border.all(
                              color: isLit ? _accent : const Color(0xFF1C2530),
                              width: 1.5,
                            ),
                            boxShadow: isLit
                                ? [
                                    BoxShadow(
                                      color: _accent.withValues(alpha: 0.6),
                                      blurRadius: 18,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),
                if (remainingSnoozes > 0)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFF1C2530)),
                      ),
                    ),
                    onPressed: () async {
                      await SynthSoundService.stop();
                      if (!widget.isTestMode) {
                        await AlarmSchedulerService.snoozeAlarm(widget.alarm, minutes: 5);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.snooze_rounded, color: Colors.white70, size: 18),
                    label: Text(
                      'SONECA +5 MIN ($remainingSnoozes RESTANTE${remainingSnoozes > 1 ? 'S' : ''})',
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: Colors.white70,
                      ),
                    ),
                  )
                else
                  const Text(
                    'LIMITE DE SONECA ATINGIDO • COMPLETE O PADRÃO',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
