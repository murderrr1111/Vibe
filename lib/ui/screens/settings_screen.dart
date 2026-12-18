import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n.dart';
import '../../core/settings.dart';
import '../../data/models.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _jamendo;

  final _sample = Track(title: 'Neon Rain', artist: 'Sample Artist', album: 'Preview', source: 'preview');

  @override
  void initState() {
    super.initState();
    _jamendo = TextEditingController(text: context.read<SettingsController>().jamendoClientId);
  }

  @override
  void dispose() {
    _jamendo.dispose();
    super.dispose();
  }

  // ---------- маленькі помічники ----------
  Widget _section(String titleKey, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Text(
              tr(context, titleKey),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
          StyledCard(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ],
      ),
    );
  }

  Widget _label(String key) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 6),
        child: Text(tr(context, key)),
      );

  Widget _seg(int value, List<(int, String)> options, ValueChanged<int> onChanged) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<int>(
        showSelectedIcon: false,
        segments: [
          for (final o in options)
            ButtonSegment<int>(
              value: o.$1,
              label: Text(tr(context, o.$2), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        selected: {value},
        onSelectionChanged: (v) => onChanged(v.first),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final hue = HSVColor.fromColor(Color(s.accent)).hue.clamp(0.0, 360.0).toDouble();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'settings')),
        actions: [
          TextButton(
            onPressed: s.resetVisual,
            child: Text(tr(context, 's_reset')),
          ),
        ],
      ),
      body: GradientBody(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _section('s_preview', [
              // живий попередній перегляд: видно всі зміни одразу
              TrackTile(track: _sample, active: true, onTap: () {}),
              TrackTile(track: _sample, onTap: () {}),
            ]),
            _section('s_appearance', [
              _label('s_theme'),
              _seg(
                s.themeMode,
                const [(0, 'theme_system'), (1, 'theme_light'), (2, 'theme_dark')],
                (v) => s.themeMode = v,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(context, 's_amoled')),
                value: s.amoled,
                onChanged: (v) => s.amoled = v,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(context, 's_gradient')),
                value: s.gradient,
                onChanged: (v) => s.gradient = v,
              ),
              _label('s_accent'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in SettingsController.accentPresets)
                    GestureDetector(
                      onTap: () => s.accent = c,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: s.accent == c ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              _label('s_hue'),
              Slider(
                value: hue,
                min: 0,
                max: 360,
                onChanged: (h) => s.accent = HSVColor.fromAHSV(1, h, 0.7, 0.95).toColor().toARGB32(),
              ),
            ]),
            _section('s_shapes', [
              _label('s_radius'),
              Slider(
                value: s.radius,
                min: 0,
                max: 32,
                divisions: 16,
                label: s.radius.round().toString(),
                onChanged: (v) => s.radius = v,
              ),
              _label('s_card_style'),
              _seg(
                s.cardStyle,
                const [(0, 'style_filled'), (1, 'style_outlined'), (2, 'style_flat')],
                (v) => s.cardStyle = v,
              ),
              _label('s_cover_shape'),
              _seg(
                s.coverShape,
                const [(0, 'shape_square'), (1, 'shape_rounded'), (2, 'shape_circle')],
                (v) => s.coverShape = v,
              ),
              _label('s_cover_size'),
              Slider(
                value: s.coverSize,
                min: 40,
                max: 96,
                divisions: 14,
                label: s.coverSize.round().toString(),
                onChanged: (v) => s.coverSize = v,
              ),
              _label('s_density'),
              _seg(
                s.density,
                const [(0, 'density_compact'), (1, 'density_normal'), (2, 'density_comfy')],
                (v) => s.density = v,
              ),
            ]),
            _section('s_text', [
              _label('s_font'),
              _seg(
                s.fontFamily,
                const [(0, 'font_default'), (1, 'font_serif'), (2, 'font_mono')],
                (v) => s.fontFamily = v,
              ),
              _label('s_font_scale'),
              Slider(
                value: s.fontScale,
                min: 0.8,
                max: 1.4,
                divisions: 12,
                label: s.fontScale.toStringAsFixed(2),
                onChanged: (v) => s.fontScale = v,
              ),
            ]),
            _section('s_layouts', [
              _label('s_library_layout'),
              _seg(
                s.libraryLayout,
                const [(0, 'layout_list'), (1, 'layout_grid')],
                (v) => s.libraryLayout = v,
              ),
              if (s.libraryLayout == 1) ...[
                _label('s_grid_columns'),
                _seg(
                  s.gridColumns,
                  const [(2, 'cols_2'), (3, 'cols_3'), (4, 'cols_4')],
                  (v) => s.gridColumns = v,
                ),
              ],
              _label('s_player_layout'),
              _seg(
                s.playerLayout,
                const [(0, 'player_classic'), (1, 'player_vinyl'), (2, 'player_minimal')],
                (v) => s.playerLayout = v,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(context, 's_mini_player')),
                value: s.showMiniPlayer,
                onChanged: (v) => s.showMiniPlayer = v,
              ),
            ]),
            _section('s_language', [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<String>(value: 'system', label: Text(tr(context, 'lang_system'))),
                    ButtonSegment<String>(value: 'uk', label: Text(tr(context, 'lang_uk'))),
                    ButtonSegment<String>(value: 'en', label: Text(tr(context, 'lang_en'))),
                  ],
                  selected: {s.language},
                  onSelectionChanged: (v) => s.language = v.first,
                ),
              ),
            ]),
            _section('s_sources', [
              Text(tr(context, 'jamendo_help'), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              TextField(
                controller: _jamendo,
                onChanged: (v) => s.jamendoClientId = v.trim(),
                decoration: InputDecoration(
                  labelText: tr(context, 's_jamendo_id'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Text(
                tr(context, 's_legal'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
