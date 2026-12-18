import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../core/theme_builder.dart';
import '../../data/models.dart';

/// Фон екрана: градієнт від кольору акценту (якщо ввімкнено в налаштуваннях).
class GradientBody extends StatelessWidget {
  const GradientBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    if (!s.gradient) return child;
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gradientTop(cs), cs.surface],
        ),
      ),
      child: child,
    );
  }
}

/// Картка, яка слухається налаштувань: радіус, стиль (заповнена / рамка / пласка), щільність.
class StyledCard extends StatelessWidget {
  const StyledCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding,
    this.margin,
    this.highlight = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;
    final r = BorderRadius.circular(s.radius);
    final pad = padding ??
        EdgeInsets.all(switch (s.density) {
          0 => 6.0,
          2 => 14.0,
          _ => 10.0,
        });

    final BoxDecoration deco;
    switch (s.cardStyle) {
      case 1:
        deco = BoxDecoration(
          borderRadius: r,
          border: Border.all(
            color: highlight ? cs.primary : cs.outlineVariant,
            width: highlight ? 1.5 : 1,
          ),
        );
      case 2:
        deco = BoxDecoration(
          borderRadius: r,
          color: highlight ? cs.primary.withValues(alpha: 0.12) : null,
        );
      default:
        deco = BoxDecoration(
          borderRadius: r,
          color: highlight ? cs.primaryContainer : cs.surfaceContainerHighest.withValues(alpha: 0.6),
        );
    }

    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Container(
        decoration: deco,
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(padding: pad, child: child),
          ),
        ),
      ),
    );
  }
}

/// Обкладинка: локальний файл → мережа → заглушка. Форма береться з налаштувань.
class Cover extends StatelessWidget {
  const Cover(this.track, {super.key, required this.size, this.shapeOverride});
  final Track track;
  final double size;
  final int? shapeOverride;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;
    final shape = shapeOverride ?? s.coverShape;

    Widget placeholder() => Container(
          width: size,
          height: size,
          color: cs.primaryContainer,
          child: Icon(Icons.music_note_rounded, size: size * 0.45, color: cs.onPrimaryContainer),
        );

    Widget img;
    final cp = track.coverPath;
    final url = track.coverUrl;
    if (cp != null && File(cp).existsSync()) {
      img = Image.file(
        File(cp),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (url != null && url.isNotEmpty) {
      img = Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else {
      img = placeholder();
    }

    if (shape == 2) return ClipOval(child: img);
    if (shape == 1) {
      return ClipRRect(borderRadius: BorderRadius.circular(math.min(s.radius, size / 2)), child: img);
    }
    return img;
  }
}

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.onLongPress,
    this.trailing,
    this.active = false,
  });

  final Track track;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final theme = Theme.of(context);
    final artist = track.artist.isEmpty ? tr(context, 'unknown_artist') : track.artist;
    final sub = track.album.isEmpty ? artist : '$artist • ${track.album}';

    return StyledCard(
      onTap: onTap,
      onLongPress: onLongPress,
      highlight: active,
      child: Row(
        children: [
          Cover(track, size: s.coverSize),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: active ? theme.colorScheme.primary : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class TrackGridTile extends StatelessWidget {
  const TrackGridTile({
    super.key,
    required this.track,
    required this.onTap,
    this.onLongPress,
    this.active = false,
  });

  final Track track;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artist = track.artist.isEmpty ? tr(context, 'unknown_artist') : track.artist;
    return StyledCard(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(8),
      onTap: onTap,
      onLongPress: onLongPress,
      highlight: active,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, cons) => Cover(track, size: cons.maxWidth),
          ),
          const SizedBox(height: 8),
          Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: active ? theme.colorScheme.primary : null,
            ),
          ),
          Text(
            artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.radius});
  final double radius;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final cs = Theme.of(context).colorScheme;
    final path = s.avatarPath;
    if (path.isNotEmpty && File(path).existsSync()) {
      return CircleAvatar(radius: radius, backgroundImage: FileImage(File(path)));
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: cs.primaryContainer,
      child: Text(s.avatarEmoji, style: TextStyle(fontSize: radius * 0.95)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: cs.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
