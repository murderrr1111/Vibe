import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class LibraryDb {
  LibraryDb._();
  static final LibraryDb instance = LibraryDb._();

  Database? _db;

  Future<Database> get _d async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'vibe.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tracks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album TEXT NOT NULL DEFAULT '',
            duration_ms INTEGER NOT NULL DEFAULT 0,
            source TEXT NOT NULL,
            remote_id TEXT,
            file_path TEXT,
            cover_path TEXT,
            cover_url TEXT,
            license TEXT,
            added_at INTEGER NOT NULL,
            favorite INTEGER NOT NULL DEFAULT 0,
            play_count INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('''
          CREATE TABLE playlists(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE playlist_tracks(
            playlist_id INTEGER NOT NULL,
            track_id INTEGER NOT NULL,
            added_at INTEGER NOT NULL,
            PRIMARY KEY(playlist_id, track_id)
          )''');
        await db.execute('''
          CREATE TABLE followed(
            mbid TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )''');
        await db.execute('''
          CREATE TABLE releases(
            mbid TEXT PRIMARY KEY,
            artist_mbid TEXT NOT NULL,
            artist_name TEXT NOT NULL,
            title TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL DEFAULT '',
            fetched_at INTEGER NOT NULL
          )''');
      },
    );
  }

  // ---------- tracks ----------
  Future<List<Track>> allTracks() async {
    final db = await _d;
    final rows = await db.query('tracks', orderBy: 'added_at DESC');
    return rows.map(Track.fromMap).toList();
  }

  Future<int> insertTrack(Track t) async {
    final db = await _d;
    return db.insert('tracks', t.toMap());
  }

  Future<void> deleteTrack(int id) async {
    final db = await _d;
    await db.delete('playlist_tracks', where: 'track_id = ?', whereArgs: [id]);
    await db.delete('tracks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setFavorite(int id, bool value) async {
    final db = await _d;
    await db.update('tracks', {'favorite': value ? 1 : 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> incrementPlay(int id) async {
    final db = await _d;
    await db.rawUpdate('UPDATE tracks SET play_count = play_count + 1 WHERE id = ?', [id]);
  }

  // ---------- playlists ----------
  Future<List<Playlist>> playlists() async {
    final db = await _d;
    final rows = await db.rawQuery('''
      SELECT p.id AS id, p.name AS name, COUNT(pt.track_id) AS cnt
      FROM playlists p
      LEFT JOIN playlist_tracks pt ON pt.playlist_id = p.id
      GROUP BY p.id
      ORDER BY p.name COLLATE NOCASE''');
    return rows
        .map((r) => Playlist(
              id: r['id'] as int,
              name: r['name'] as String,
              count: (r['cnt'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<int> createPlaylist(String name) async {
    final db = await _d;
    return db.insert('playlists', {'name': name});
  }

  Future<void> deletePlaylist(int id) async {
    final db = await _d;
    await db.delete('playlist_tracks', where: 'playlist_id = ?', whereArgs: [id]);
    await db.delete('playlists', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addToPlaylist(int playlistId, int trackId) async {
    final db = await _d;
    await db.insert(
      'playlist_tracks',
      {
        'playlist_id': playlistId,
        'track_id': trackId,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeFromPlaylist(int playlistId, int trackId) async {
    final db = await _d;
    await db.delete(
      'playlist_tracks',
      where: 'playlist_id = ? AND track_id = ?',
      whereArgs: [playlistId, trackId],
    );
  }

  Future<List<Track>> playlistTracks(int playlistId) async {
    final db = await _d;
    final rows = await db.rawQuery('''
      SELECT t.* FROM tracks t
      JOIN playlist_tracks pt ON pt.track_id = t.id
      WHERE pt.playlist_id = ?
      ORDER BY pt.added_at''', [playlistId]);
    return rows.map(Track.fromMap).toList();
  }

  // ---------- followed artists & releases ----------
  Future<List<FollowedArtist>> followed() async {
    final db = await _d;
    final rows = await db.query('followed', orderBy: 'name COLLATE NOCASE');
    return rows
        .map((r) => FollowedArtist(
              mbid: r['mbid'] as String,
              name: r['name'] as String,
              note: (r['note'] as String?) ?? '',
            ))
        .toList();
  }

  Future<void> follow(FollowedArtist a) async {
    final db = await _d;
    await db.insert(
      'followed',
      {'mbid': a.mbid, 'name': a.name, 'note': a.note},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> unfollow(String mbid) async {
    final db = await _d;
    await db.delete('followed', where: 'mbid = ?', whereArgs: [mbid]);
    await db.delete('releases', where: 'artist_mbid = ?', whereArgs: [mbid]);
  }

  Future<List<Release>> releases() async {
    final db = await _d;
    final rows = await db.query('releases');
    return rows.map(Release.fromMap).toList();
  }

  Future<void> replaceReleases(String artistMbid, List<Release> list) async {
    final db = await _d;
    final batch = db.batch();
    batch.delete('releases', where: 'artist_mbid = ?', whereArgs: [artistMbid]);
    for (final r in list) {
      batch.insert('releases', r.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
