import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'settings_service.dart';

class SoundService {
  static final SoundService instance = SoundService._internal();
  SoundService._internal();

  final AudioPlayer _successPlayer = AudioPlayer();
  final AudioPlayer _errorPlayer = AudioPlayer();
  final AudioPlayer _scanPlayer = AudioPlayer();
  final List<AudioPlayer> _tapPlayers =
      List.generate(3, (_) => AudioPlayer());
  int _tapIndex = 0;
  bool _tapInitialized = false;
  DateTime _lastTap = DateTime.fromMillisecondsSinceEpoch(0);

  bool _enabled = true;
  bool _vibrationEnabled = true;

  void setEnabled(bool value) => _enabled = value;
  void setVibrationEnabled(bool value) => _vibrationEnabled = value;
  bool get enabled => _enabled;
  bool get vibrationEnabled => _vibrationEnabled;

  Future<void> _play(AudioPlayer player, String asset) async {
    if (!_enabled) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset), volume: SettingsService.instance.volumeLevel.clamp(0.1, 1.0));
    } catch (_) {}
  }

  Future<void> playTap() async {
    if (!SettingsService.instance.buttonSound) return;
    final now = DateTime.now();
    if (now.difference(_lastTap).inMilliseconds < 45) return;
    _lastTap = now;
    final vol = SettingsService.instance.volumeLevel.clamp(0.1, 1.0);
    try {
      if (!_tapInitialized) {
        _tapInitialized = true;
        for (final p in _tapPlayers) {
          if (!kIsWeb) {
            await p.setPlayerMode(PlayerMode.lowLatency);
          }
          await p.setReleaseMode(ReleaseMode.stop);
        }
      }
      final p = _tapPlayers[_tapIndex];
      _tapIndex = (_tapIndex + 1) % _tapPlayers.length;
      if (p.state == PlayerState.playing) {
        await p.stop();
      }
      await p.play(AssetSource('audio/tap.mp3'), volume: vol);
    } catch (_) {}
  }

  Future<void> playSuccess() async {
    await _play(_successPlayer, 'audio/success.mp3');
  }

  Future<void> playError() async {
    await _play(_errorPlayer, 'audio/error.mp3');
  }

  Future<void> playScan() async {
    await _play(_scanPlayer, 'audio/scan.mp3');
  }


  double get _strength =>
      SettingsService.instance.vibrationLevel.clamp(0.1, 1.0);

  Future<void> vibrateLight() async {
    if (!_vibrationEnabled) return;
    if (kIsWeb) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
      return;
    }
    try {
      if (await Vibration.hasVibrator() != true) return;
      if (await Vibration.hasAmplitudeControl() == true) {
        await Vibration.vibrate(
            duration: 50,
            amplitude: (_strength * 255).round().clamp(1, 255));
      } else {
        await Vibration.vibrate(duration: 20 + (_strength * 60).round());
      }
    } catch (_) {}
  }

  Future<void> vibrateMedium() async {
    if (!_vibrationEnabled) return;
    if (kIsWeb) {
      try {
        await HapticFeedback.mediumImpact();
      } catch (_) {}
      return;
    }
    try {
      if (await Vibration.hasVibrator() != true) return;
      if (await Vibration.hasAmplitudeControl() == true) {
        await Vibration.vibrate(
            duration: 150, amplitude: (_strength * 255).round().clamp(1, 255));
      } else {
        await Vibration.vibrate(duration: 50 + (_strength * 250).round());
      }
    } catch (_) {}
  }

  Future<void> vibrateStrong() async {
    if (!_vibrationEnabled) return;
    if (kIsWeb) {
      try {
        await HapticFeedback.heavyImpact();
      } catch (_) {}
      return;
    }
    try {
      if (await Vibration.hasVibrator() != true) return;
      if (await Vibration.hasAmplitudeControl() == true) {
        final a = (_strength * 255).round().clamp(1, 255);
        await Vibration.vibrate(
            pattern: [0, 100, 50, 100], intensities: [0, a, 0, a]);
      } else {
        final d = 40 + (_strength * 160).round();
        await Vibration.vibrate(pattern: [0, d, 50, d]);
      }
    } catch (_) {}
  }

  void dispose() {
    _successPlayer.dispose();
    _errorPlayer.dispose();
    _scanPlayer.dispose();
    for (final p in _tapPlayers) {
      p.dispose();
    }
  }
}