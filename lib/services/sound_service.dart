import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Pure-Dart procedural PCM WAV sound synthesizer (no external audio assets).
class SoundService {
  bool enabled = true;
  bool musicEnabled = true;
  static const int _sampleRate = 22050;

  AudioPlayer? _bgmPlayer;
  Uint8List? _bgmWav;

  Uint8List? _unscrewWav;
  Uint8List? _screwInWav;
  Uint8List? _blockedWav;
  Uint8List? _dropWav;
  Uint8List? _woodHitWav;
  Uint8List? _winWav;
  Uint8List? _loseWav;
  Uint8List? _chestWav;
  Uint8List? _boosterWav;

  Future<void> _playBytes(Uint8List bytes) async {
    if (!enabled) return;
    try {
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.release);
      await player.play(BytesSource(bytes));
      player.onPlayerComplete.listen((_) => player.dispose());
    } catch (_) {
      // Ignore audio errors on headless tests or restricted environments.
    }
  }

  void playUnscrew() {
    _unscrewWav ??= _synthSweep(
      startFreq: 520,
      endFreq: 980,
      durationSec: 0.09,
      volume: 0.25,
    );
    _playBytes(_unscrewWav!);
  }

  void playScrewIn() {
    _screwInWav ??= _synthSweep(
      startFreq: 760,
      endFreq: 380,
      durationSec: 0.08,
      volume: 0.25,
    );
    _playBytes(_screwInWav!);
  }

  void playBlocked() {
    _blockedWav ??= _synthSweep(
      startFreq: 190,
      endFreq: 120,
      durationSec: 0.14,
      volume: 0.30,
      square: true,
    );
    _playBytes(_blockedWav!);
  }

  void playPlankDrop() {
    // Intentionally silent (removed low bass drop sound per user preference).
  }

  void playWoodHit() {
    _woodHitWav ??= _synthSweep(
      startFreq: 780,
      endFreq: 620,
      durationSec: 0.025,
      volume: 0.09,
    );
    _playBytes(_woodHitWav!);
  }

  void playWin() {
    _winWav ??= _synthArpeggio(
      freqs: const [523.25, 659.25, 783.99, 1046.50],
      noteDuration: 0.11,
      volume: 0.26,
    );
    _playBytes(_winWav!);
  }

  void playLose() {
    _loseWav ??= _synthArpeggio(
      freqs: const [392.0, 349.23, 293.66],
      noteDuration: 0.16,
      volume: 0.24,
    );
    _playBytes(_loseWav!);
  }

  void playChest() {
    _chestWav ??= _synthArpeggio(
      freqs: const [587.33, 739.99, 880.0, 1174.66],
      noteDuration: 0.09,
      volume: 0.28,
    );
    _playBytes(_chestWav!);
  }

  void playBooster() {
    _boosterWav ??= _synthSweep(
      startFreq: 420,
      endFreq: 1240,
      durationSec: 0.22,
      volume: 0.24,
    );
    _playBytes(_boosterWav!);
  }

  /// Starts a gentle synthesized acoustic marimba BGM loop.
  Future<void> startMusic() async {
    if (!musicEnabled) return;
    try {
      _bgmWav ??= _synthBgmLoop();
      _bgmPlayer ??= AudioPlayer();
      await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer!.setVolume(0.20);
      await _bgmPlayer!.play(BytesSource(_bgmWav!));
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    try {
      await _bgmPlayer?.stop();
    } catch (_) {}
  }

  Future<void> setMusicEnabled(bool value) async {
    musicEnabled = value;
    if (value) {
      await startMusic();
    } else {
      await stopMusic();
    }
  }

  Uint8List _synthBgmLoop() {
    // Whisper-soft, seamless ambient chord pad (no beats, no sharp attacks).
    const durationSec = 8.0;
    final total = (_sampleRate * durationSec).round();
    final data = Int16List(total);

    const chordA = [261.63, 329.63, 392.00, 493.88]; // Cmaj7
    const chordB = [174.61, 220.00, 261.63, 329.63]; // Fmaj7

    for (var i = 0; i < total; i++) {
      final u = i / total; // 0..1 seamless loop phase
      // Smooth crossfade between chord A and chord B with cosine window
      final blend = 0.5 - 0.5 * math.cos(2 * math.pi * u);
      var sample = 0.0;
      for (var k = 0; k < chordA.length; k++) {
        final t = i / _sampleRate;
        sample += math.sin(2 * math.pi * chordA[k] * t) * (1.0 - blend);
        sample += math.sin(2 * math.pi * chordB[k] * t) * blend;
      }
      sample = (sample / chordA.length) * 0.06;
      data[i] = (sample * 32767).round().clamp(-32767, 32767);
    }
    return _wrapWav(data);
  }

  Uint8List _synthSweep({
    required double startFreq,
    required double endFreq,
    required double durationSec,
    required double volume,
    bool square = false,
  }) {
    final samples = (_sampleRate * durationSec).round();
    final data = Int16List(samples);
    var phase = 0.0;
    for (var i = 0; i < samples; i++) {
      final t = i / samples;
      final freq = startFreq + (endFreq - startFreq) * t;
      phase += 2 * math.pi * freq / _sampleRate;
      final env = (1.0 - t) * (t < 0.08 ? t / 0.08 : 1.0);
      final raw = square ? (math.sin(phase) >= 0 ? 1.0 : -1.0) : math.sin(phase);
      data[i] = (raw * env * volume * 32767).round().clamp(-32767, 32767);
    }
    return _wrapWav(data);
  }

  Uint8List _synthArpeggio({
    required List<double> freqs,
    required double noteDuration,
    required double volume,
  }) {
    final perNote = (_sampleRate * noteDuration).round();
    final data = Int16List(perNote * freqs.length);
    for (var n = 0; n < freqs.length; n++) {
      final f = freqs[n];
      for (var i = 0; i < perNote; i++) {
        final t = i / perNote;
        final env = (1.0 - t * 0.85) * (t < 0.06 ? t / 0.06 : 1.0);
        final sample = math.sin(2 * math.pi * f * i / _sampleRate);
        data[n * perNote + i] =
            (sample * env * volume * 32767).round().clamp(-32767, 32767);
      }
    }
    return _wrapWav(data);
  }

  Uint8List _wrapWav(Int16List pcm) {
    final byteLen = pcm.length * 2;
    final buf = ByteData(44 + byteLen);
    // RIFF header
    buf.setUint8(0, 0x52); // R
    buf.setUint8(1, 0x49); // I
    buf.setUint8(2, 0x46); // F
    buf.setUint8(3, 0x46); // F
    buf.setUint32(4, 36 + byteLen, Endian.little);
    buf.setUint8(8, 0x57); // W
    buf.setUint8(9, 0x41); // A
    buf.setUint8(10, 0x56); // V
    buf.setUint8(11, 0x45); // E
    // fmt chunk
    buf.setUint8(12, 0x66); // f
    buf.setUint8(13, 0x6D); // m
    buf.setUint8(14, 0x74); // t
    buf.setUint8(15, 0x20); // space
    buf.setUint32(16, 16, Endian.little);
    buf.setUint16(20, 1, Endian.little); // PCM
    buf.setUint16(22, 1, Endian.little); // Mono
    buf.setUint32(24, _sampleRate, Endian.little);
    buf.setUint32(28, _sampleRate * 2, Endian.little);
    buf.setUint16(32, 2, Endian.little);
    buf.setUint16(34, 16, Endian.little);
    // data chunk
    buf.setUint8(36, 0x64); // d
    buf.setUint8(37, 0x61); // a
    buf.setUint8(38, 0x74); // t
    buf.setUint8(39, 0x61); // a
    buf.setUint32(40, byteLen, Endian.little);
    for (var i = 0; i < pcm.length; i++) {
      buf.setInt16(44 + i * 2, pcm[i], Endian.little);
    }
    return buf.buffer.asUint8List();
  }
}
