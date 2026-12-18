import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../data/models.dart';
import '../../data/releases_controller.dart';
import '../widgets/common.dart';

/// Новинки виконавців, яких ти відстежуєш (дані MusicBrainz, кешуються для офлайну).
class ReleasesScreen extends StatelessWidget {
  const ReleasesScreen({super.key});

  String _typeLabel(BuildContext c, String type) {
    switch (type) {
      case 'Album':
        return tr(c, 'type_album');
      case 'Single':
        return tr(c, 'type_single');
      case 'EP':
        return tr(c, 'type_ep');
      default:
        return tr(c, 'type_other');
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final rel = context.watch<ReleasesController>();
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;

    final window = s.releaseWindow;
    final now = DateTime.now();
    final list = rel.releases.where((r) {
      if (window == 0) return true;
      final d = r.parsedDate;
      if (d == null) return false;
      return now.difference(d).inDays <= window;
    }).toList();

    Widget body;
    if (rel.artists.isEmpty) {
      body = EmptyState(
        icon: Icons.person_search_rounded,
        text: tr(context, 'no_followed'),
        action: FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ArtistsScreen()),
          ),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: Text(tr(context, 'follow_artists')),
        ),
      );
    } else {
      body = Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                for (final (days, key) in const [
                  (30, 'window_30'),
                  (90, 'window_90'),
                  (365, 'window_365'),
                  (0, 'window_all'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tr(context, key)),
                      selected: window == days,
                      onSelected: (_) => s.releaseWindow = days,
                    ),
                  ),
              ],
            ),
          ),
          if (rel.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 16, color: cs.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(context, 'error_updating'),
                      style: TextStyle(color: cs.error, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? EmptyState(icon: Icons.new_releases_outlined, text: tr(context, 'no_releases'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: list.length,
                    itemBuilder: (context, i) => _ReleaseCard(
                      release: list[i],
                      subtitle:
                          '${list[i].artistName} • ${_typeLabel(context, list[i].type)}'
                          '${list[i].parsedDate == null ? '' : ' • ${list[i].date.length >= 10 ? list[i].date : _fmtDate(list[i].parsedDate!)}'}',
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              [
                if (rel.lastUpdated != null) '${tr(context, 'last_updated')}: ${_fmtDate(rel.lastUpdated!)}',
                tr(context, 'releases_footnote'),
              ].join('\n'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'tab_releases')),
        actions: [
          rel.refreshing
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                )
              : IconButton(
                  tooltip: tr(context, 'refresh'),
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: rel.artists.isEmpty ? null : rel.refreshAll,
                ),
          IconButton(
            tooltip: tr(context, 'follow_artists'),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ArtistsScreen()),
            ),
          ),
        ],
      ),
      body: GradientBody(child: body),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release, required this.subtitle});
  final Release release;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;
    final fake = Track(
      title: release.title,
      artist: release.artistName,
      source: 'mb',
      coverUrl: release.coverUrl,
    );
    return StyledCard(
      child: Row(
        children: [
          Cover(fake, size: s.coverSize),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  release.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Пошук і підписка на виконавців.
class ArtistsScreen extends StatefulWidget {
  const ArtistsScreen({super.key});

  @override
  State<ArtistsScreen> createState() => _ArtistsScreenState();
}

class _ArtistsScreenState extends State<ArtistsScreen> {
  final _ctrl = TextEditingController();
  List<FollowedArtist> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    final rel = context.read<ReleasesController>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await rel.searchArtists(q);
      if (!mounted) return;
      setState(() => _results = r);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rel = context.watch<ReleasesController>();
    final cs = Theme.of(context).colorScheme;

    Widget artistRow(FollowedArtist a, {required bool followed}) {
      return StyledCard(
        child: Row(
          children: [
            Icon(Icons.person_rounded, color: cs.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.name, style: Theme.of(context).textTheme.titleMedium),
                  if (a.note.isNotEmpty)
                    Text(
                      a.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            followed
                ? TextButton(
                    onPressed: () => rel.unfollow(a.mbid),
                    child: Text(tr(context, 'unfollow')),
                  )
                : FilledButton.tonal(
                    onPressed: () => rel.follow(a),
                    child: Text(tr(context, 'follow')),
                  ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'artists_title'))),
      body: GradientBody(
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: tr(context, 'artist_search'),
                  isDense: true,
                  border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
                ),
              ),
            ),
            if (_loading)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${tr(context, 'error_generic')}\n$_error',
                  style: TextStyle(color: cs.error),
                ),
              ),
            for (final a in _results) artistRow(a, followed: rel.isFollowed(a.mbid)),
            if (rel.artists.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Text(tr(context, 'followed_artists'), style: Theme.of(context).textTheme.titleSmall),
              ),
              for (final a in rel.artists) artistRow(a, followed: true),
            ],
          ],
        ),
      ),
    );
  }
}
