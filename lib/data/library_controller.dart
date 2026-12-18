import 'dart:io';

import 'package:flutter/foundation.dart';

import 'db.dart';
import 'file_services.dart';
import 'models.dart';

class LibraryController extends ChangeNotifier {
  final LibraryDb _db = LibraryDb.instance;

  List<Track> tracks = [];
  List<Playlist> playlists = [];

  /// remoteId → прогрес завантаження 0..1
  final Map<String, double> downloads = {};

  List<Track> get favorites => tracks.where((t) => t.favorite).toList();

  int get totalPlays => tracks.fold(0, (a, t) => a + t.playCount);

  double get totalHours => tracks.fold<int>(0, (a, t) => a + t.durationMs) / 3600000.0;

  Future<void> load() async {
    tracks = await _db.allTracks();
    playlists = await _db.playlists();
    notifyListeners();
  }

  Track? savedVersion(Track t) {
    final rid = t.remoteId;
    if (rid == null) return null;
    for (final x in tracks) {
      if (x.source == t.source && x.remoteId == rid) return x;
    }
    return null;
  }

  bool isSaved(Track t) => savedVersion(t) != null;

  /// Повертає текст помилки або null, якщо все добре.
  Future<String?> saveOffline(Track t) async {
    final key = t.remoteId;
    if (key == null || downloads.containsKey(key) || isSaved(t)) return null;
    downloads[key] = 0;
    notifyListeners();
    try {
      await DownloadService().saveJamendo(t, onProgress: (p) {
        downloads[key] = p;
        notifyListeners();
      });
      await load();
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      downloads.remove(key);
      notifyListeners();
    }
  }

  Future<int> importFiles() async {
    final n = await ImportService().importAudio();
    if (n > 0) await load();
    return n;
  }

  Future<void> delete(Track t) async {
    final id = t.id;
    if (id == null) return;
    await _db.deleteTrack(id);
    for (final path in [t.filePath, t.coverPath]) {
      if (path == null) continue;
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await load();
  }

  Future<void> toggleFavorite(Track t) async {
    final id = t.id;
    if (id == null) return;
    await _db.setFavorite(id, !t.favorite);
    await load();
  }

  Future<void> bumpPlay(int id) async {
    await _db.incrementPlay(id);
    final i = tracks.indexWhere((t) => t.id == id);
    if (i >= 0) {
      tracks[i] = tracks[i].copyWith(playCount: tracks[i].playCount + 1);
      notifyListeners();
    }
  }

  // ---------- плейлисти ----------
  Future<int> createPlaylist(String name) async {
    final id = await _db.createPlaylist(name);
    await load();
    return id;
  }

  Future<void> deletePlaylist(int id) async {
    await _db.deletePlaylist(id);
    await load();
  }

  Future<void> addToPlaylist(int playlistId, Track t) async {
    final id = t.id;
    if (id == null) return;
    await _db.addToPlaylist(playlistId, id);
    await load();
  }

  Future<void> removeFromPlaylist(int playlistId, Track t) async {
    final id = t.id;
    if (id == null) return;
    await _db.removeFromPlaylist(playlistId, id);
    await load();
  }

  Future<List<Track>> playlistTracks(int playlistId) => _db.playlistTracks(playlistId);
}
