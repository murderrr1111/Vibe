import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';
import '../widgets/common.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const PlayerScreen()),
  );
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pc = context.watch<PlayerController>();
    final s = context.watch<SettingsController>();
    final t = pc.current;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(tr(context, 'now_playing')),
        actions: [
          PopupMenuButton<int>(
            tooltip: tr(context, 'sleep_timer'),
            icon: Icon(pc.sleepMinutes > 0 ? Icons.bedtime : Icons.bedtime_outlined),
            onSelected: pc.setSleep,
            itemBuilder: (ctx) => [
              for (final m in const [0, 15, 30, 60])
                PopupMenuItem<int>(
                  value: m,
                  child: Text(m == 0 ? tr(ctx, 'sleep_off') : '$m ${tr(ctx, 'min')}'),
                ),
            ],
          ),
        ],
      ),
      body: GradientBody(
        child: t == null
            ? EmptyState(icon: Icons.music_off_rounded, text: tr(context, 'nothing_playing'))
            : SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: switch (s.playerLayout) {
                      1 => _VinylLayout(track: t, pc: pc),
                      2 => _MinimalLayout(track: t, pc: pc),
                      _ => _ClassicLayout(track: t, pc: pc),
                    },
                  ),
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Розкладки
// ---------------------------------------------------------------------------

class _ClassicLayout extends StatelessWidget {
  const _ClassicLayout({required this.track, required this.pc});
  final Track track;
  final PlayerController pc;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, cons) {
            final size = math.min(cons.maxWidth, 340.0);
            return Cover(track, size: size);
          },
        ),
        const SizedBox(height: 24),
        _TitleBlock(track: track, align: CrossAxisAlignment.center),
        const SizedBox(height: 8),
        _SeekBar(player: pc.player),
        _Controls(pc: pc),
        _InfoLine(track: track, pc: pc),
      ],
    );
  }
}

class _VinylLayout extends StatefulWidget {
  const _VinylLayout({required this.track, required this.pc});
  final Track track;
  final PlayerController pc;

  @override
  State<_VinylLayout> createState() => _VinylLayoutState();
}

class _VinylLayoutState extends State<_VinylLayout> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playing = widget.pc.playing;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (playing && !_spin.isAnimating) {
        _spin.repeat();
      } else if (!playing && _spin.isAnimating) {
        _spin.stop();
      }
    });

    final cs = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, cons) {
            final size = math.min(cons.maxWidth, 320.0);
            return RotationTransition(
              turns: _spin,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF111111)),
                    ),
                    for (final inset in const [0.06, 0.12, 0.18])
                      Container(
                        margin: EdgeInsets.all(size * inset),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white12),
                        ),
                      ),
                    Cover(widget.track, size: size * 0.48, shapeOverride: 2),
                    Container(
                      width: size * 0.06,
                      height: size * 0.06,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surface),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        _TitleBlock(track: widget.track, align: CrossAxisAlignment.center),
        const SizedBox(height: 8),
        _SeekBar(player: widget.pc.player),
        _Controls(pc: widget.pc),
        _InfoLine(track: widget.track, pc: widget.pc),
      ],
    );
  }
}

class _MinimalLayout extends StatelessWidget {
  const _MinimalLayout({required this.track, required this.pc});
  final Track track;
  final PlayerController pc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artist = track.artist.isEmpty ? tr(context, 'unknown_artist') : track.artist;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          track.title,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, height: 1.05),
        ),
        const SizedBox(height: 12),
        Text(
          artist,
          style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 48),
        _SeekBar(player: pc.player),
        _Controls(pc: pc),
        _InfoLine(track: track, pc: pc),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Спільні частини
// ---------------------------------------------------------------------------

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.track, required this.align});
  final Track track;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artist = track.artist.isEmpty ? tr(context, 'unknown_artist') : track.artist;
    final textAlign = align == CrossAxisAlignment.center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          track.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.player});
  final AudioPlayer player;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _drag;

  String _fmt(Duration d) {
    final sec = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$sec';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration?>(
      stream: widget.player.durationStream,
      builder: (context, ds) {
        final dur = ds.data ?? Duration.zero;
        final maxMs = dur.inMilliseconds.toDouble();
        return StreamBuilder<Duration>(
          stream: widget.player.positionStream,
          builder: (context, ps) {
            final pos = ps.data ?? Duration.zero;
            final upper = maxMs > 0 ? maxMs : 1.0;
            final value = (_drag ?? pos.inMilliseconds.toDouble()).clamp(0.0, upper).toDouble();
            return Column(
              children: [
                Slider(
                  value: value,
                  max: upper,
                  onChanged: maxMs > 0 ? (v) => setState(() => _drag = v) : null,
                  onChangeEnd: (v) {
                    widget.player.seek(Duration(milliseconds: v.round()));
                    setState(() => _drag = null);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmt(Duration(milliseconds: value.round()))),
                      Text(_fmt(dur)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.pc});
  final PlayerController pc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            tooltip: tr(context, 'shuffle'),
            icon: Icon(Icons.shuffle_rounded, color: pc.shuffle ? cs.primary : null),
            onPressed: pc.toggleShuffle,
          ),
          IconButton(
            iconSize: 38,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: pc.previous,
          ),
          FilledButton(
            style: FilledButton.styleFrom(shape: const CircleBorder(), padding: const EdgeInsets.all(18)),
            onPressed: pc.togglePlay,
            child: Icon(pc.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 40),
          ),
          IconButton(
            iconSize: 38,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: pc.next,
          ),
          IconButton(
            tooltip: tr(context, 'repeat'),
            icon: Icon(
              pc.loop == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
              color: pc.loop == LoopMode.off ? null : cs.primary,
            ),
            onPressed: pc.cycleRepeat,
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.track, required this.pc});
  final Track track;
  final PlayerController pc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final lines = <String>[
      if (track.license != null && track.license!.isNotEmpty)
        '${tr(context, 'license_label')}: ${track.license}',
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          for (final l in lines) Text(l, style: style, textAlign: TextAlign.center),
          if (pc.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${tr(context, 'playback_error')}: ${pc.error}',
                style: TextStyle(color: cs.error, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
