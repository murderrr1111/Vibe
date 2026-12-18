import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'db.dart';
import 'models.dart';

class AppPaths {
  static Future<Directory> musicDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'music'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<Directory> profileDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'profile'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}

/// Завантаження треків Jamendo на пристрій для офлайн-прослуховування.
class DownloadService {
  Future<Track> saveJamendo(Track t, {void Function(double)? onProgress}) async {
    final url = t.downloadUrl ?? t.streamUrl;
    if (url == null || url.isEmpty) throw Exception('No download URL');

    final dir = await AppPaths.musicDir();
    final client = http.Client();
    File? file;
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');

      final ext = _extFor(resp.headers['content-type']);
      file = File(p.join(dir.path, 'jamendo_${t.remoteId}.$ext'));
      final sink = file.openWrite();
      final total = resp.contentLength ?? 0;
      var got = 0;
      var lastReported = 0.0;
      try {
        await for (final chunk in resp.stream) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) {
            final prog = got / total;
            if (prog - lastReported >= 0.02) {
              lastReported = prog;
              onProgress?.call(prog);
            }
          }
        }
      } finally {
        await sink.close();
      }

      String? coverPath;
      final coverUrl = t.coverUrl;
      if (coverUrl != null && coverUrl.isNotEmpty) {
        try {
          final cr = await http.get(Uri.parse(coverUrl)).timeout(const Duration(seconds: 20));
          if (cr.statusCode == 200) {
            final cf = File(p.join(dir.path, 'jamendo_${t.remoteId}.jpg'));
            await cf.writeAsBytes(cr.bodyBytes);
            coverPath = cf.path;
          }
        } catch (_) {
          // обкладинка не критична
        }
      }

      final saved = t.copyWith(filePath: file.path, coverPath: coverPath);
      final id = await LibraryDb.instance.insertTrack(saved);
      return saved.copyWith(id: id);
    } catch (_) {
      if (file != null && await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  String _extFor(String? contentType) {
    final c = (contentType ?? '').toLowerCase();
    if (c.contains('ogg')) return 'ogg';
    if (c.contains('flac')) return 'flac';
    if (c.contains('mp4') || c.contains('aac')) return 'm4a';
    return 'mp3';
  }
}

/// Імпорт власних аудіофайлів (куплені на Bandcamp, з Internet Archive, з інших джерел).
class ImportService {
  /// Повертає кількість доданих треків.
  Future<int> importAudio() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
    if (res == null) return 0;

    final dir = await AppPaths.musicDir();
    var n = 0;
    for (final f in res.files) {
      final src = f.path;
      if (src == null) continue;
      try {
        final stamp = DateTime.now().microsecondsSinceEpoch;
        final dest = p.join(dir.path, 'import_${stamp}_${p.basename(src)}');
        await File(src).copy(dest);
        final parsed = _parseName(p.basenameWithoutExtension(src));
        await LibraryDb.instance.insertTrack(Track(
          title: parsed.$2,
          artist: parsed.$1,
          source: 'import',
          filePath: dest,
        ));
        n++;
      } catch (_) {
        // пропускаємо файл, який не вдалося скопіювати
      }
    }
    return n;
  }

  /// «Artist - Title» → (artist, title).
  (String, String) _parseName(String base) {
    final cleaned = base.replaceAll('_', ' ').trim();
    final i = cleaned.indexOf(' - ');
    if (i > 0) {
      return (cleaned.substring(0, i).trim(), cleaned.substring(i + 3).trim());
    }
    return ('', cleaned);
  }

  /// Вибір фото для аватара. Повертає шлях до копії в теці застосунку.
  Future<String?> pickAvatar() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    final src = res?.files.single.path;
    if (src == null) return null;
    final dir = await AppPaths.profileDir();
    final dest = p.join(dir.path, 'avatar_${DateTime.now().millisecondsSinceEpoch}${p.extension(src)}');
    await File(src).copy(dest);
    return dest;
  }
}
