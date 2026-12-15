import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../audio/opus_clip.dart';

/// Plays one word's recording at a time.
abstract class WordAudioPlayer {
  /// Plays [clip] and completes when it has finished (or was stopped).
  Future<void> play(OpusClip clip);

  Future<void> stop();
}

/// The real player: writes the clip as an Ogg file (Android, web) or a CAF
/// file (iOS) in the app's temporary folder and plays it from there.
class DeviceWordAudioPlayer implements WordAudioPlayer {
  /// Plays that ran to their end (checked by the device tests).
  @visibleForTesting
  int finishedPlays = 0;

  /// Length of the last clip as the platform decoder measured it.
  @visibleForTesting
  Duration? lastDuration;

  AudioPlayer? _player;
  Completer<void>? _done;
  File? _lastFile;
  var _count = 0;

  bool get _apple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<AudioPlayer> _ready() async {
    final existing = _player;
    if (existing != null) return existing;
    final player = AudioPlayer();
    // Play even when the phone is on silent (iOS), without ducking others.
    await player.setAudioContext(
      AudioContextConfig(respectSilence: false, stayAwake: false).build(),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    player.onPlayerComplete.listen((_) {
      finishedPlays++;
      _finish();
    });
    player.onDurationChanged.listen((d) => lastDuration = d);
    return _player = player;
  }

  void _finish() {
    final done = _done;
    _done = null;
    if (done != null && !done.isCompleted) done.complete();
  }

  @override
  Future<void> play(OpusClip clip) async {
    final player = await _ready();
    await stop();
    final done = _done = Completer<void>();
    if (kIsWeb) {
      await player.play(
        BytesSource(OpusFiles.ogg(clip), mimeType: 'audio/ogg'),
      );
    } else {
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/word_${_count++}.${_apple ? 'caf' : 'ogg'}',
      );
      await file.writeAsBytes(
        _apple ? OpusFiles.caf(clip) : OpusFiles.ogg(clip),
        flush: true,
      );
      final old = _lastFile;
      _lastFile = file;
      if (old != null && old.existsSync()) old.deleteSync();
      await player.play(DeviceFileSource(file.path));
    }
    // A clip is a second or two; never wait forever on a missed event.
    final length = Duration(microseconds: clip.totalSamples * 1000000 ~/ 48000);
    await done.future.timeout(
      length + const Duration(seconds: 3),
      onTimeout: _finish,
    );
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
    _finish();
  }
}
