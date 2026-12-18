import 'dart:async';

import 'package:flutter/foundation.dart';

import 'db.dart';
import 'models.dart';
import 'musicbrainz_client.dart';

/// Виконавці, яких ти відстежуєш, і їхні релізи (кешуються локально, тож офлайн теж видно).
class ReleasesController extends ChangeNotifier {
  final LibraryDb _db = LibraryDb.instance;
  final MusicBrainzClient _mb = MusicBrainzClient();

  List<FollowedArtist> artists = [];
  List<Release> releases = [];
  bool refreshing = false;
  String? error;
  DateTime? lastUpdated;

  Future<void> load() async {
    artists = await _db.followed();
    releases = await _db.releases();
    _recalc();
    notifyListeners();

    final stale = lastUpdated == null || DateTime.now().difference(lastUpdated!) > const Duration(hours: 12);
    if (artists.isNotEmpty && stale) unawaited(refreshAll());
  }

  void _recalc() {
    releases.sort((a, b) {
      final da = a.parsedDate ?? DateTime(1900);
      final dbb = b.parsedDate ?? DateTime(1900);
      return dbb.compareTo(da);
    });
    if (releases.isEmpty) {
      lastUpdated = null;
    } else {
      final ms = releases.fold<int>(0, (m, r) => r.fetchedAt > m ? r.fetchedAt : m);
      lastUpdated = DateTime.fromMillisecondsSinceEpoch(ms);
    }
  }

  bool isFollowed(String mbid) => artists.any((a) => a.mbid == mbid);

  Future<List<FollowedArtist>> searchArtists(String query) => _mb.searchArtists(query);

  Future<void> follow(FollowedArtist a) async {
    await _db.follow(a);
    artists = await _db.followed();
    notifyListeners();
    try {
      await _db.replaceReleases(a.mbid, await _mb.releasesFor(a));
      error = null;
    } catch (e) {
      error = e.toString();
    }
    releases = await _db.releases();
    _recalc();
    notifyListeners();
  }

  Future<void> unfollow(String mbid) async {
    await _db.unfollow(mbid);
    artists = await _db.followed();
    releases = await _db.releases();
    _recalc();
    notifyListeners();
  }

  Future<void> refreshAll() async {
    if (refreshing || artists.isEmpty) return;
    refreshing = true;
    error = null;
    notifyListeners();
    try {
      for (final a in List<FollowedArtist>.of(artists)) {
        await _db.replaceReleases(a.mbid, await _mb.releasesFor(a));
      }
    } catch (e) {
      error = e.toString();
    }
    refreshing = false;
    releases = await _db.releases();
    _recalc();
    notifyListeners();
  }
}
