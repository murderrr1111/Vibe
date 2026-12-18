import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../data/jamendo_client.dart';
import '../../data/library_controller.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';
import '../widgets/common.dart';

/// Каталог легальної музики (Jamendo, Creative Commons): слухай онлайн або збережи для офлайну.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();
  final _keyCtrl = TextEditingController();
  int _order = 0; // 0 популярні, 1 нові
  Future<List<Track>>? _future;
  String _loadedForKey = '';

  @override
  void dispose() {
    _search.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _load() {
    final id = context.read<SettingsController>().jamendoClientId;
    if (id.isEmpty) return;
    final hasQuery = _search.text.trim().isNotEmpty;
    setState(() {
      _loadedForKey = id;
      _future = JamendoClient(id).tracks(
        search: _search.text,
        order: hasQuery ? 'relevance' : (_order == 0 ? 'popularity_month' : 'releasedate_desc'),
      );
    });
  }

  Future<void> _save(Track t) async {
    final lib = context.read<LibraryController>();
    final messenger = ScaffoldMessenger.of(context);
    final failed = tr(context, 'download_failed');
    final err = await lib.saveOffline(t);
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text('$failed: $err')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final key = s.jamendoClientId;

    if (key.isNotEmpty && key != _loadedForKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'tab_discover'))),
      body: GradientBody(child: key.isEmpty ? _keyCard(context, s) : _content(context)),
    );
  }

  Widget _keyCard(BuildContext context, SettingsController s) {
    return ListView(
      padding: const EdgeInsets.only(top: 12),
      children: [
        StyledCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(context, 'jamendo_key_title'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(tr(context, 'jamendo_help')),
              const SizedBox(height: 12),
              TextField(
                controller: _keyCtrl,
                decoration: InputDecoration(
                  hintText: tr(context, 'jamendo_key_hint'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  final v = _keyCtrl.text.trim();
                  if (v.isNotEmpty) s.jamendoClientId = v;
                },
                child: Text(tr(context, 'save')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: tr(context, 'discover_search'),
              isDense: true,
              border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              ChoiceChip(
                label: Text(tr(context, 'popular')),
                selected: _order == 0,
                onSelected: (_) {
                  _order = 0;
                  _search.clear();
                  _load();
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text(tr(context, 'newest')),
                selected: _order == 1,
                onSelected: (_) {
                  _order = 1;
                  _search.clear();
                  _load();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Track>>(
            future: _future,
            builder: (context, snap) {
              if (_future == null || snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return EmptyState(
                  icon: Icons.cloud_off_rounded,
                  text: '${tr(context, 'error_generic')}\n${snap.error}',
                  action: OutlinedButton(onPressed: _load, child: Text(tr(context, 'retry'))),
                );
              }
              final tracks = snap.data ?? const <Track>[];
              if (tracks.isEmpty) {
                return EmptyState(icon: Icons.search_off_rounded, text: tr(context, 'nothing_found'));
              }
              return _list(context, tracks);
            },
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, List<Track> tracks) {
    final lib = context.watch<LibraryController>();
    final pc = context.watch<PlayerController>();
    final cs = Theme.of(context).colorScheme;

    // Якщо трек уже збережений — граємо локальну копію.
    final queue = [for (final t in tracks) lib.savedVersion(t) ?? t];

    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      itemCount: tracks.length,
      itemBuilder: (context, i) {
        final t = tracks[i];
        final rid = t.remoteId;
        final saved = lib.isSaved(t);
        final progress = rid == null ? null : lib.downloads[rid];
        final active = pc.current?.remoteId == rid && pc.current?.source == t.source;

        Widget trailing;
        if (saved) {
          trailing = Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(Icons.download_done_rounded, color: cs.primary),
          );
        } else if (progress != null) {
          trailing = Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 3, value: progress > 0 ? progress : null),
            ),
          );
        } else {
          trailing = IconButton(
            tooltip: tr(context, 'save_offline'),
            icon: const Icon(Icons.download_rounded),
            onPressed: () => _save(t),
          );
        }

        return TrackTile(
          track: t,
          active: active,
          trailing: trailing,
          onTap: () => context.read<PlayerController>().playQueue(queue, i),
        );
      },
    );
  }
}
