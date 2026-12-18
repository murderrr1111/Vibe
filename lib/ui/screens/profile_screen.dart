import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../data/file_services.dart';
import '../../data/library_controller.dart';
import '../../data/releases_controller.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final lib = context.watch<LibraryController>();
    final rel = context.watch<ReleasesController>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final name = s.profileName.isEmpty ? tr(context, 'default_name') : s.profileName;

    Widget stat(String value, String label) => Expanded(
          child: StyledCard(
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'tab_profile')),
        actions: [
          IconButton(
            tooltip: tr(context, 'settings'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: GradientBody(
        child: ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 24),
          children: [
            Center(child: Avatar(radius: 52)),
            const SizedBox(height: 12),
            Center(child: Text(name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
            if (s.profileBio.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 6, 32, 0),
                child: Text(
                  s.profileBio,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ProfileEditScreen()),
                ),
                icon: const Icon(Icons.edit_rounded),
                label: Text(tr(context, 'edit_profile')),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  stat('${lib.tracks.length}', tr(context, 'stat_tracks')),
                  stat('${lib.totalPlays}', tr(context, 'stat_plays')),
                  stat(lib.totalHours.toStringAsFixed(1), tr(context, 'stat_hours')),
                ],
              ),
            ),
            if (rel.artists.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text(tr(context, 'followed_artists'), style: theme.textTheme.titleSmall),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [for (final a in rel.artists) Chip(label: Text(a.name))],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;

  static const _emojis = [
    '🎧', '🎵', '🎸', '🥁', '🎹', '🎤', '🎷', '🎻', '🦊', '🐱', '🐼', '🦉',
    '🌙', '🔥', '🌈', '⚡', '🍀', '🌸', '🚀', '👾', '💿', '📻', '🖤', '😎',
  ];

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsController>();
    _name = TextEditingController(text: s.profileName);
    _bio = TextEditingController(text: s.profileBio);
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final s = context.read<SettingsController>();
    final path = await ImportService().pickAvatar();
    if (path != null) s.avatarPath = path;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'edit_profile'))),
      body: GradientBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Center(child: Avatar(radius: 56)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(tr(context, 'avatar_photo')),
                ),
                const SizedBox(width: 8),
                if (s.avatarPath.isNotEmpty)
                  TextButton(
                    onPressed: () => s.avatarPath = '',
                    child: Text(tr(context, 'avatar_remove')),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(tr(context, 'avatar_emoji'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in _emojis)
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      s.avatarEmoji = e;
                      s.avatarPath = '';
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: (s.avatarPath.isEmpty && s.avatarEmoji == e)
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              onChanged: (v) => s.profileName = v.trim(),
              decoration: InputDecoration(
                labelText: tr(context, 'name'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              onChanged: (v) => s.profileBio = v.trim(),
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: tr(context, 'bio'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
