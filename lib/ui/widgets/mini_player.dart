import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../player/player_controller.dart';
import '../screens/player_screen.dart';
import 'common.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final pc = context.watch<PlayerController>();
    final s = context.watch<SettingsController>();
    final t = pc.current;
    if (t == null) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final artist = t.artist.isEmpty ? tr(context, 'unknown_artist') : t.artist;

    return StyledCard(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
      onTap: () => openPlayer(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Cover(t, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                    Text(
                      artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(pc.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                onPressed: pc.togglePlay,
              ),
              IconButton(icon: const Icon(Icons.skip_next_rounded), onPressed: pc.next),
            ],
          ),
          StreamBuilder<Duration?>(
            stream: pc.player.durationStream,
            builder: (context, ds) {
              final total = ds.data?.inMilliseconds ?? 0;
              return StreamBuilder<Duration>(
                stream: pc.player.positionStream,
                builder: (context, ps) {
                  final pos = ps.data?.inMilliseconds ?? 0;
                  final v = total > 0 ? (pos / total).clamp(0.0, 1.0).toDouble() : 0.0;
                  return Padding(
                    padding: EdgeInsets.only(left: 4, right: 8, top: 2, bottom: s.density == 0 ? 0 : 2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: v, minHeight: 3),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
