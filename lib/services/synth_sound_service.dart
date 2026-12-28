import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

enum SynthPreset {
  cyberPulse('Pulso Cibernético'),
  orbitalArp('Arpejo Orbital'),
  crystalSonar('Sonar Cristalino');

  final String label;
  const SynthPreset(this.label);
}

class SynthSoundService {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> playPreview(SynthPreset preset) async {
    await stop();
    final wavBytes = generateWavBytes(preset);
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.play(BytesSource(wavBytes));
  }

  static Future<void> playFilePreview(String filePath) async {
    await stop();
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.play(DeviceFileSource(filePath));
  }

  static Future<void> stop() async {
    await _player.stop();
  }

  static Uint8List generateWavBytes(SynthPreset preset) {
    const int sampleRate = 44100;
    const double durationSeconds = 1.6;
    final int numSamples = (sampleRate * durationSeconds).toInt();
    final Int16List samples = Int16List(numSamples);

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      double signal = 0.0;

      switch (preset) {
        case SynthPreset.cyberPulse:
          final double step = t % 0.8;
          double freq = 0.0;
          if (step < 0.15) {
            freq = 587.33;
          } else if (step >= 0.20 && step < 0.35) {
            freq = 880.00;
          }
          if (freq > 0) {
            final double env = sin((step % 0.15) / 0.15 * pi);
            signal = (sin(2 * pi * freq * t) * 0.7 +
                    sin(2 * pi * (freq * 1.5) * t) * 0.3) *
                env;
          }
          break;

        case SynthPreset.orbitalArp:
          const List<double> notes = [440.0, 523.25, 659.25, 987.77];
          final int noteIndex = ((t / 0.4) % notes.length).floor();
          final double localT = t % 0.4;
          final double freq = notes[noteIndex];
          final double env = exp(-localT * 6.5) * min(1.0, localT * 40);
          signal = sin(2 * pi * freq * t) * env;
          break;

        case SynthPreset.crystalSonar:
          final double cycleT = t % 1.6;
          const double freq = 1046.50;
          final double mainPing = exp(-cycleT * 5.0) * sin(2 * pi * freq * t);
          final double echoPing = cycleT > 0.35
              ? 0.45 * exp(-(cycleT - 0.35) * 6.0) * sin(2 * pi * freq * t)
              : 0.0;
          signal = (mainPing + echoPing) * min(1.0, cycleT * 50);
          break;
      }

      samples[i] = (signal.clamp(-1.0, 1.0) * 28000).toInt();
    }

    return _encodeWav(samples, sampleRate);
  }

  static Uint8List _encodeWav(Int16List samples, int sampleRate) {
    final int byteRate = sampleRate * 2;
    final int dataSize = samples.length * 2;
    final ByteData buffer = ByteData(44 + dataSize);

    buffer.setUint32(0, 0x52494646, Endian.big);
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    buffer.setUint32(8, 0x57415645, Endian.big);

    buffer.setUint32(12, 0x666d7420, Endian.big);
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, byteRate, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);

    buffer.setUint32(36, 0x64617461, Endian.big);
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }

    return buffer.buffer.asUint8List();
  }
}
