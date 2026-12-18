import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data/library_controller.dart';
import '../data/models.dart';

class PlayerController extends ChangeNotifier {
  PlayerController(this._library) {
    player.currentIndexStream.listen(_onIndex);
    player.playerStateStream.listen((_) => notifyListeners());
    player.shuffleModeEnabledStream.listen((_) => notifyListeners());
    player.loopModeStream.listen((_) => notifyListeners());
    player.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace st) {
        error = e.toString();
        notifyListeners();
      },
    );
  }

  final AudioPlayer player = AudioPlayer();
  final LibraryController _library;

  List<Track> queue = const [];
  Track? current;
  String? error;

  Timer? _sleepTimer;
  int sleepMinutes = 0;
  Track? _counted;

  bool get playing => player.playing;
  bool get shuffle => player.shuffleModeEnabled;
  LoopMode get loop => player.loopMode;

  Future<void> playQueue(List<Track> tracks, int index) async {
    if (tracks.isEmpty) return;
    error = null;
    queue = List<Track>.of(tracks);
    current = queue[index];
    _count(current!);
    notifyListeners();
    try {
      final source = ConcatenatingAudioSource(children: queue.map(_toSource).toList());
      await player.setAudioSource(source, initialIndex: index, initialPosition: Duration.zero);
      unawaited(player.play());
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  AudioSource _toSource(Track t) {
    final local = t.filePath;
    final Uri uri;
    if (local != null && File(local).existsSync()) {
      uri = Uri.file(local);
    } else if (t.streamUrl != null) {
      uri = Uri.parse(t.streamUrl!);
    } else {
      uri = Uri.file(local ?? '/missing');
    }

    Uri? art;
    if (t.coverPath != null && File(t.coverPath!).existsSync()) {
      art = Uri.file(t.coverPath!);
    } else if (t.coverUrl != null) {
      art = Uri.tryParse(t.coverUrl!);
    }

    return AudioSource.uri(
      uri,
      tag: MediaItem(
        id: '${t.source}:${t.id ?? t.remoteId ?? t.title}',
        title: t.title,
        artist: t.artist.isEmpty ? null : t.artist,
        album: t.album.isEmpty ? null : t.album,
        artUri: art,
        duration: t.durationMs > 0 ? Duration(milliseconds: t.durationMs) : null,
      ),
    );
  }

  void _onIndex(int? i) {
    if (i == null || i < 0 || i >= queue.length) return;
    current = queue[i];
    _count(current!);
    notifyListeners();
  }

  void _count(Track t) {
    if (identical(_counted, t)) return;
    _counted = t;
    final id = t.id;
    if (id != null) unawaited(_library.bumpPlay(id));
  }

  void togglePlay() {
    if (player.playing) {
      player.pause();
    } else {
      unawaited(player.play());
    }
  }

  void next() => player.seekToNext();

  void previous() {
    if (player.position > const Duration(seconds: 3)) {
      player.seek(Duration.zero);
    } else {
      player.seekToPrevious();
    }
  }

  Future<void> toggleShuffle() async {
    final enable = !player.shuffleModeEnabled;
    await player.setShuffleModeEnabled(enable);
    if (enable) await player.shuffle();
  }

  Future<void> cycleRepeat() {
    final next = switch (player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    return player.setLoopMode(next);
  }

  void setSleep(int minutes) {
    _sleepTimer?.cancel();
    sleepMinutes = minutes;
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        player.pause();
        sleepMinutes = 0;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  /// Викликати перед видаленням треку, щоб не лишити «привид» у плеєрі.
  Future<void> stopIfCurrent(Track t) async {
    if (t.id != null && current?.id == t.id) {
      await player.stop();
      current = null;
      queue = const [];
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    player.dispose();
    super.dispose();
  }
}
