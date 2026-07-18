import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Global Audio Service to handle game background music dynamically across screens.
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _musicPlayer = AudioPlayer();
  String? _currentUrl;
  bool _isMusicEnabled = true;

  // Royalty-free loopable background tracks
  static const String lobbyUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';
  static const String gameplayUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3';
  static const String authUrl = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3';

  /// Initializes the player and sets the release mode to loop.
  Future<void> initialize() async {
    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      // Set initial low volume for background ambient effect
      await _musicPlayer.setVolume(0.25);
    } catch (e) {
      debugPrint('Failed to initialize AudioService: $e');
    }
  }

  /// Sets music playback state (enabled/disabled).
  void setMusicEnabled(bool enabled) {
    _isMusicEnabled = enabled;
    if (!enabled) {
      _musicPlayer.pause();
    } else {
      if (_currentUrl != null) {
        _playUrl(_currentUrl!);
      }
    }
  }

  /// Gets current music status.
  bool get isMusicEnabled => _isMusicEnabled;

  /// Plays the lobby/home ambient theme.
  void playLobby() {
    _playUrl(lobbyUrl);
  }

  /// Plays the intense gameplay theme.
  void playGameplay() {
    _playUrl(gameplayUrl);
  }

  /// Plays the login/signup screen theme.
  void playAuth() {
    _playUrl(authUrl);
  }

  Future<void> _playUrl(String url) async {
    _currentUrl = url;
    if (!_isMusicEnabled) return;

    try {
      // Don't restart the track if it is already playing
      if (_musicPlayer.state == PlayerState.playing && _currentUrl == url) {
        return;
      }
      await _musicPlayer.stop();
      await _musicPlayer.play(UrlSource(url));
    } catch (e) {
      debugPrint('Error playing background audio: $e');
    }
  }

  /// Stops all background music playback.
  void stop() {
    _musicPlayer.stop();
    _currentUrl = null;
  }
}
