class Track {
  Track({
    this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.durationMs = 0,
    required this.source,
    this.remoteId,
    this.filePath,
    this.coverPath,
    this.coverUrl,
    this.license,
    this.streamUrl,
    this.downloadUrl,
    int? addedAt,
    this.favorite = false,
    this.playCount = 0,
  }) : addedAt = addedAt ?? DateTime.now().millisecondsSinceEpoch;

  final int? id;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  /// 'jamendo' | 'import'
  final String source;
  final String? remoteId;
  final String? filePath;
  final String? coverPath;
  final String? coverUrl;
  final String? license;

  /// Тимчасові поля (в БД не зберігаються): лише для треків з «Відкрити».
  final String? streamUrl;
  final String? downloadUrl;

  final int addedAt;
  final bool favorite;
  final int playCount;

  bool get isOffline => filePath != null;

  Track copyWith({
    int? id,
    String? filePath,
    String? coverPath,
    bool? favorite,
    int? playCount,
  }) {
    return Track(
      id: id ?? this.id,
      title: title,
      artist: artist,
      album: album,
      durationMs: durationMs,
      source: source,
      remoteId: remoteId,
      filePath: filePath ?? this.filePath,
      coverPath: coverPath ?? this.coverPath,
      coverUrl: coverUrl,
      license: license,
      streamUrl: streamUrl,
      downloadUrl: downloadUrl,
      addedAt: addedAt,
      favorite: favorite ?? this.favorite,
      playCount: playCount ?? this.playCount,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'duration_ms': durationMs,
        'source': source,
        'remote_id': remoteId,
        'file_path': filePath,
        'cover_path': coverPath,
        'cover_url': coverUrl,
        'license': license,
        'added_at': addedAt,
        'favorite': favorite ? 1 : 0,
        'play_count': playCount,
      };

  factory Track.fromMap(Map<String, Object?> m) => Track(
        id: m['id'] as int?,
        title: m['title'] as String,
        artist: m['artist'] as String,
        album: (m['album'] as String?) ?? '',
        durationMs: (m['duration_ms'] as int?) ?? 0,
        source: m['source'] as String,
        remoteId: m['remote_id'] as String?,
        filePath: m['file_path'] as String?,
        coverPath: m['cover_path'] as String?,
        coverUrl: m['cover_url'] as String?,
        license: m['license'] as String?,
        addedAt: m['added_at'] as int?,
        favorite: ((m['favorite'] as int?) ?? 0) == 1,
        playCount: (m['play_count'] as int?) ?? 0,
      );
}

class Playlist {
  const Playlist({required this.id, required this.name, this.count = 0});
  final int id;
  final String name;
  final int count;
}

class FollowedArtist {
  const FollowedArtist({required this.mbid, required this.name, this.note = ''});
  final String mbid;
  final String name;
  final String note;
}

class Release {
  Release({
    required this.mbid,
    required this.artistMbid,
    required this.artistName,
    required this.title,
    required this.type,
    required this.date,
    int? fetchedAt,
  }) : fetchedAt = fetchedAt ?? DateTime.now().millisecondsSinceEpoch;

  final String mbid;
  final String artistMbid;
  final String artistName;
  final String title;

  /// Album | Single | EP | Broadcast | Other | ''
  final String type;

  /// 'YYYY' | 'YYYY-MM' | 'YYYY-MM-DD' | ''
  final String date;
  final int fetchedAt;

  String get coverUrl => 'https://coverartarchive.org/release-group/$mbid/front-250';

  DateTime? get parsedDate {
    if (date.isEmpty) return null;
    final parts = date.split('-');
    final y = int.tryParse(parts[0]);
    if (y == null) return null;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1;
    final d = parts.length > 2 ? (int.tryParse(parts[2]) ?? 1) : 1;
    return DateTime(y, m, d);
  }

  Map<String, Object?> toMap() => {
        'mbid': mbid,
        'artist_mbid': artistMbid,
        'artist_name': artistName,
        'title': title,
        'type': type,
        'date': date,
        'fetched_at': fetchedAt,
      };

  factory Release.fromMap(Map<String, Object?> m) => Release(
        mbid: m['mbid'] as String,
        artistMbid: m['artist_mbid'] as String,
        artistName: m['artist_name'] as String,
        title: m['title'] as String,
        type: (m['type'] as String?) ?? '',
        date: (m['date'] as String?) ?? '',
        fetchedAt: m['fetched_at'] as int?,
      );
}
