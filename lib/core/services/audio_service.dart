import 'dart:async';

import 'package:just_audio/just_audio.dart';

import 'media_resolver.dart';

/// Plays the audio clips (narration per language).
abstract interface class AudioService {
  /// Starts playing [path]. Returns false when the recording is not available.
  Future<bool> play(String? path);

  Future<void> stop();
}

final class JustAudioService implements AudioService {
  JustAudioService(this._resolver) : _player = AudioPlayer();

  final MediaResolver _resolver;
  final AudioPlayer _player;

  @override
  Future<bool> play(String? path) async {
    final media = await _resolver.resolve(path);
    if (media == null) return false;
    try {
      await _player.stop();
      switch (media) {
        case AssetMedia(:final path):
          await _player.setAsset(path);
        case FileMedia(:final path):
          await _player.setFilePath(path);
      }
      unawaited(_player.play());
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> stop() => _player.stop();
}

/// Silent audio for tests.
final class SilentAudioService implements AudioService {
  final List<String?> played = [];

  @override
  Future<bool> play(String? path) async {
    played.add(path);
    return false;
  }

  @override
  Future<void> stop() async {}
}
