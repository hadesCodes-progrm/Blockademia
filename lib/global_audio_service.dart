import 'package:audioplayers/audioplayers.dart';

class GlobalAudioService {
  static final GlobalAudioService _instance = GlobalAudioService._internal();
  factory GlobalAudioService() => _instance;
  GlobalAudioService._internal();

  final AudioPlayer _musicPlayer = AudioPlayer();
  final AudioPlayer _soundPlayer = AudioPlayer();
  bool _isMusicEnabled = true;
  bool _isSoundEnabled = true;

  bool get isMusicEnabled => _isMusicEnabled;
  bool get isSoundEnabled => _isSoundEnabled;

  Future<void> playBackgroundMusic() async {
    if (!_isMusicEnabled) return;

    try {
      await _musicPlayer.stop();
      await _musicPlayer.play(AssetSource('audio/ambiencemusic.wav'));
      _musicPlayer.setReleaseMode(ReleaseMode.loop);
    } catch (e) {
      print('Music error: $e');
    }
  }

  Future<void> stopBackgroundMusic() async {
    await _musicPlayer.stop();
  }

  Future<void> playSound(String sound) async {
    if (!_isSoundEnabled) return;

    try {
      // Handle different file extensions
      String soundPath = 'audio/$sound';
      if (sound == 'timetick10sec') {
        soundPath += '.m4a';
      } else if (sound == 'ambiencemusic') {
        soundPath += '.wav';
      } else {
        soundPath += '.ogg';
      }

      await _soundPlayer.play(AssetSource(soundPath));
    } catch (e) {
      print('Sound error for $sound: $e');
    }
  }

  void setMusicEnabled(bool value) {
    _isMusicEnabled = value;
    if (value) {
      playBackgroundMusic();
    } else {
      stopBackgroundMusic();
    }
  }

  void setSoundEnabled(bool value) {
    _isSoundEnabled = value;
  }

  void dispose() {
    _musicPlayer.dispose();
    _soundPlayer.dispose();
  }
}
