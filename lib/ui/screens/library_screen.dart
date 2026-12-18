import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../data/library_controller.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import '../widgets/track_actions.dart';
import '../widgets/track_collection.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _q = '';

  Future<void> _import() async {
    final lib = context.read<LibraryController>();
    final messenger = ScaffoldMessenger.of(context);
    final prefix = tr(context, 'import_done');
    final n = await lib.importFiles();
    messenger.showSnackBar(SnackBar(content: Text('$prefix: $n')));
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final q = _q.trim().toLowerCase();
    final filtered = q.isEmpty
        ? lib.tracks
        : lib.tracks
            .where((t) => t.title.toLowerCase().contains(q) || t.artist.toLowerCase().contains(q))
            .toList();

    final importButton = FilledButton.icon(
      onPressed: _import,
      icon: const Icon(Icons.file_upload_outlined),
      label: Text(tr(context, 'import_files')),
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'tab_library')),
          actions: [
            IconButton(
              tooltip: tr(context, 'import_files'),
              icon: const Icon(Icons.file_upload_outlined),
              onPressed: _import,
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: tr(context, 'tab_tracks')),
              Tab(text: tr(context, 'tab_favorites')),
              Tab(text: tr(context, 'tab_playlists')),
            ],
          ),
        ),
        body: GradientBody(
          child: TabBarView(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: TextField(
                      onChanged: (v) => setState(() => _q = v),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: tr(context, 'search_hint'),
                        isDense: true,
                        border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TrackCollection(
                      tracks: filtered,
                      emptyIcon: Icons.library_music_outlined,
                      emptyText: '${tr(context, 'empty_library')}\n\n${tr(context, 'import_hint')}',
                      emptyAction: lib.tracks.isEmpty ? importButton : null,
                    ),
                  ),
                ],
              ),
              TrackCollection(
                tracks: lib.favorites,
                emptyIcon: Icons.favorite_border,
                emptyText: tr(context, 'empty_favorites'),
              ),
              const _PlaylistsTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  const _PlaylistsTab();

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final cs = Theme.of(context).colorScheme;

    Future<void> create() async {
      final name = await askText(
        context,
        title: tr(context, 'new_playlist'),
        hint: tr(context, 'playlist_name'),
      );
      if (name != null) await lib.createPlaylist(name);
    }

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      children: [
        StyledCard(
          onTap: create,
          child: Row(
            children: [
              Icon(Icons.add_rounded, color: cs.primary),
              const SizedBox(width: 12),
              Text(tr(context, 'new_playlist'), style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
        if (lib.playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              tr(context, 'no_playlists'),
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
        for (final p in lib.playlists)
          StyledCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => PlaylistScreen(playlist: p)),
            ),
            child: Row(
              children: [
                Icon(Icons.queue_music_rounded, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                      Text('${p.count}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    final msg = '${tr(context, 'delete_confirm')} «${p.name}»?';
                    if (await confirmDialog(context, msg)) await lib.deletePlaylist(p.id);
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.playlist});
  final Playlist playlist;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  late Future<List<Track>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<LibraryController>().playlistTracks(widget.playlist.id);
  }

  void _reload() {
    setState(() {
      _future = context.read<LibraryController>().playlistTracks(widget.playlist.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.read<LibraryController>();
    return Scaffold(
      appBar: AppBar(title: Text(widget.playlist.name)),
      body: GradientBody(
        child: FutureBuilder<List<Track>>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            return TrackCollection(
              tracks: snap.data!,
              emptyIcon: Icons.queue_music_rounded,
              emptyText: tr(context, 'empty_playlist'),
              onRemoveFromPlaylist: (t) async {
                await lib.removeFromPlaylist(widget.playlist.id, t);
                _reload();
              },
            );
          },
        ),
      ),
    );
  }
}
