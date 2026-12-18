import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Jamendo: музика під ліцензіями Creative Commons, офіційне API.
/// Безкоштовний client_id: https://devportal.jamendo.com
class JamendoClient {
  JamendoClient(this.clientId);

  final String clientId;
  static const _base = 'https://api.jamendo.com/v3.0';

  Future<List<Track>> tracks({
    String? search,
    String order = 'popularity_month',
    int limit = 40,
    int offset = 0,
  }) async {
    final q = <String, String>{
      'client_id': clientId,
      'format': 'json',
      'limit': '$limit',
      'offset': '$offset',
      'order': order,
      'audiodownload_allowed': 'true',
      'imagesize': '300',
    };
    if (search != null && search.trim().isNotEmpty) {
      q['search'] = search.trim();
    }
    final uri = Uri.parse('$_base/tracks/').replace(queryParameters: q);
    final r = await http.get(uri).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Jamendo HTTP ${r.statusCode}');
    }
    final body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    final headers = body['headers'] as Map<String, dynamic>?;
    if (headers != null && headers['status'] == 'failed') {
      throw Exception((headers['error_message'] ?? 'Jamendo error').toString());
    }
    final results = (body['results'] as List? ?? const []).cast<Map<String, dynamic>>();
    return results.map(_toTrack).toList();
  }

  Track _toTrack(Map<String, dynamic> j) {
    final stream = j['audio'] as String?;
    final dl = j['audiodownload'] as String?;
    return Track(
      title: (j['name'] ?? '').toString(),
      artist: (j['artist_name'] ?? '').toString(),
      album: (j['album_name'] ?? '').toString(),
      durationMs: ((j['duration'] as num?)?.toInt() ?? 0) * 1000,
      source: 'jamendo',
      remoteId: '${j['id']}',
      coverUrl: (j['image'] ?? j['album_image']) as String?,
      license: j['license_ccurl'] as String?,
      streamUrl: stream,
      downloadUrl: (dl != null && dl.isNotEmpty) ? dl : stream,
    );
  }
}
