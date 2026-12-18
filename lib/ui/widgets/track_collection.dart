import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/settings.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';
import 'common.dart';
import 'track_actions.dart';

/// Список або сітка треків залежно від налаштувань. Натискання запускає чергу.
class TrackCollection extends StatelessWidget {
  const TrackCollection({
    super.key,
    required this.tracks,
    required this.emptyIcon,
    required this.emptyText,
    this.emptyAction,
    this.onRemoveFromPlaylist,
  });

  final List<Track> tracks;
  final IconData emptyIcon;
  final String emptyText;
  final Widget? emptyAction;
  final Future<void> Function(Track)? onRemoveFromPlaylist;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final pc = context.watch<PlayerController>();

    if (tracks.isEmpty) {
      return EmptyState(icon: emptyIcon, text: emptyText, action: emptyAction);
    }

    bool isActive(Track t) => t.id != null && pc.current?.id == t.id;

    void play(int i) => context.read<PlayerController>().playQueue(tracks, i);

    if (s.libraryLayout == 1) {
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: s.gridColumns,
          childAspectRatio: s.gridColumns >= 3 ? 0.72 : 0.8,
        ),
        itemCount: tracks.length,
        itemBuilder: (c, i) => TrackGridTile(
          track: tracks[i],
          active: isActive(tracks[i]),
          onTap: () => play(i),
          onLongPress: () => showTrackMenu(c, tracks[i], onRemoveFromPlaylist: onRemoveFromPlaylist),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      itemCount: tracks.length,
      itemBuilder: (c, i) => TrackTile(
        track: tracks[i],
        active: isActive(tracks[i]),
        onTap: () => play(i),
        onLongPress: () => showTrackMenu(c, tracks[i], onRemoveFromPlaylist: onRemoveFromPlaylist),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => showTrackMenu(c, tracks[i], onRemoveFromPlaylist: onRemoveFromPlaylist),
        ),
      ),
    );
  }
}
