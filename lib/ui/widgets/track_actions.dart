import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../data/library_controller.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';

Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
}) async {
  final c = TextEditingController(text: initial);
  final res = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(ctx, 'cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr(ctx, 'ok'))),
      ],
    ),
  );
  return (res == null || res.isEmpty) ? null : res;
}

Future<bool> confirmDialog(BuildContext context, String message) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(ctx, 'cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(ctx, 'ok'))),
      ],
    ),
  );
  return res ?? false;
}

Future<void> showTrackMenu(
  BuildContext context,
  Track t, {
  Future<void> Function(Track)? onRemoveFromPlaylist,
}) {
  final lib = context.read<LibraryController>();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(t.favorite ? Icons.favorite : Icons.favorite_border),
            title: Text(tr(ctx, t.favorite ? 'favorite_remove' : 'favorite_add')),
            onTap: () {
              Navigator.pop(ctx);
              lib.toggleFavorite(t);
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: Text(tr(ctx, 'add_to_playlist')),
            onTap: () {
              Navigator.pop(ctx);
              pickPlaylistFor(context, t);
            },
          ),
          if (onRemoveFromPlaylist != null)
            ListTile(
              leading: const Icon(Icons.playlist_remove_rounded),
              title: Text(tr(ctx, 'remove_from_playlist')),
              onTap: () {
                Navigator.pop(ctx);
                onRemoveFromPlaylist(t);
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text(tr(ctx, 'delete_track')),
            onTap: () {
              Navigator.pop(ctx);
              deleteTrackWithConfirm(context, t);
            },
          ),
        ],
      ),
    ),
  );
}

Future<void> deleteTrackWithConfirm(BuildContext context, Track t) async {
  final msg = '${tr(context, 'delete_confirm')} «${t.title}»?';
  final player = context.read<PlayerController>();
  final lib = context.read<LibraryController>();
  final ok = await confirmDialog(context, msg);
  if (!ok) return;
  await player.stopIfCurrent(t);
  await lib.delete(t);
}

Future<void> pickPlaylistFor(BuildContext context, Track t) {
  final lib = context.read<LibraryController>();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(Icons.add_rounded),
            title: Text(tr(ctx, 'new_playlist')),
            onTap: () async {
              Navigator.pop(ctx);
              final name = await askText(
                context,
                title: tr(context, 'new_playlist'),
                hint: tr(context, 'playlist_name'),
              );
              if (name == null) return;
              final id = await lib.createPlaylist(name);
              await lib.addToPlaylist(id, t);
            },
          ),
          for (final p in lib.playlists)
            ListTile(
              leading: const Icon(Icons.queue_music_rounded),
              title: Text(p.name),
              trailing: Text('${p.count}'),
              onTap: () {
                Navigator.pop(ctx);
                lib.addToPlaylist(p.id, t);
              },
            ),
        ],
      ),
    ),
  );
}
