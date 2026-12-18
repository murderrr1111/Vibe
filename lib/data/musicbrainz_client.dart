import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// MusicBrainz: відкрита база метаданих (виконавці, релізи).
/// Правила API: обов'язковий User-Agent з контактом і не більше 1 запиту/сек.
/// Обкладинки: Cover Art Archive.
class MusicBrainzClient {
  // TODO: заміни контакт на свій email.
  static const _ua = 'VibePlayer/0.1 (personal project; you@example.com)';
  static const _base = 'https://musicbrainz.org/ws/2';

  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  Future<Map<String, dynamic>> _get(String path, Map<String, String> q) async {
    final wait = const Duration(milliseconds: 1100) - DateTime.now().difference(_last);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    _last = DateTime.now();

    final uri = Uri.parse('$_base/$path').replace(queryParameters: {...q, 'fmt': 'json'});
    final r = await http
        .get(uri, headers: {'User-Agent': _ua, 'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('MusicBrainz HTTP ${r.statusCode}');
    }
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  Future<List<FollowedArtist>> searchArtists(String name) async {
    final j = await _get('artist', {'query': name, 'limit': '8'});
    final list = (j['artists'] as List? ?? const []).cast<Map<String, dynamic>>();
    return list.map((a) {
      final parts = <String>[
        if ((a['disambiguation'] as String?)?.isNotEmpty ?? false) a['disambiguation'] as String,
        if ((a['country'] as String?)?.isNotEmpty ?? false) a['country'] as String,
        if ((a['type'] as String?)?.isNotEmpty ?? false) a['type'] as String,
      ];
      return FollowedArtist(
        mbid: a['id'] as String,
        name: (a['name'] ?? '').toString(),
        note: parts.join(' • '),
      );
    }).toList();
  }

  Future<List<Release>> releasesFor(FollowedArtist a) async {
    final out = <Release>[];
    var offset = 0;
    while (offset < 300) {
      final j = await _get('release-group', {
        'artist': a.mbid,
        'limit': '100',
        'offset': '$offset',
      });
      final groups = (j['release-groups'] as List? ?? const []).cast<Map<String, dynamic>>();
      final total = (j['release-group-count'] as int?) ?? groups.length;
      for (final g in groups) {
        out.add(Release(
          mbid: g['id'] as String,
          artistMbid: a.mbid,
          artistName: a.name,
          title: (g['title'] ?? '').toString(),
          type: (g['primary-type'] ?? '').toString(),
          date: (g['first-release-date'] ?? '').toString(),
        ));
      }
      offset += 100;
      if (groups.isEmpty || offset >= total) break;
    }
    return out;
  }
}
