import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Усі налаштування (візуал, мова, профіль) зберігаються локально.
class SettingsController extends ChangeNotifier {
  SettingsController(this._p);

  final SharedPreferences _p;

  static const accentPresets = <int>[
    0xFF7C4DFF, 0xFF2979FF, 0xFF00B8D4, 0xFF00C853, 0xFFAEEA00, 0xFFFFD600,
    0xFFFF9100, 0xFFFF3D00, 0xFFF50057, 0xFFD500F9, 0xFF8D6E63, 0xFF90A4AE,
  ];

  static const _visualKeys = <String>[
    'themeMode', 'amoled', 'gradient', 'accent', 'radius', 'cardStyle', 'fontFamily',
    'fontScale', 'coverShape', 'coverSize', 'libraryLayout', 'gridColumns',
    'playerLayout', 'density', 'showMiniPlayer',
  ];

  int _i(String k, int d) => _p.getInt(k) ?? d;
  double _d(String k, double d) => _p.getDouble(k) ?? d;
  bool _b(String k, bool d) => _p.getBool(k) ?? d;
  String _s(String k, String d) => _p.getString(k) ?? d;

  void _set(String k, Object v) {
    if (v is int) {
      _p.setInt(k, v);
    } else if (v is double) {
      _p.setDouble(k, v);
    } else if (v is bool) {
      _p.setBool(k, v);
    } else if (v is String) {
      _p.setString(k, v);
    }
    notifyListeners();
  }

  // ---------- візуал ----------
  /// 0 системна, 1 світла, 2 темна
  int get themeMode => _i('themeMode', 0);
  set themeMode(int v) => _set('themeMode', v);

  bool get amoled => _b('amoled', false);
  set amoled(bool v) => _set('amoled', v);

  bool get gradient => _b('gradient', true);
  set gradient(bool v) => _set('gradient', v);

  int get accent => _i('accent', accentPresets.first);
  set accent(int v) => _set('accent', v);

  double get radius => _d('radius', 16);
  set radius(double v) => _set('radius', v);

  /// 0 заповнена, 1 з рамкою, 2 пласка
  int get cardStyle => _i('cardStyle', 0);
  set cardStyle(int v) => _set('cardStyle', v);

  /// 0 системний, 1 serif, 2 monospace
  int get fontFamily => _i('fontFamily', 0);
  set fontFamily(int v) => _set('fontFamily', v);

  double get fontScale => _d('fontScale', 1.0);
  set fontScale(double v) => _set('fontScale', v);

  /// 0 квадрат, 1 заокруглена, 2 коло
  int get coverShape => _i('coverShape', 1);
  set coverShape(int v) => _set('coverShape', v);

  double get coverSize => _d('coverSize', 56);
  set coverSize(double v) => _set('coverSize', v);

  /// 0 список, 1 сітка
  int get libraryLayout => _i('libraryLayout', 0);
  set libraryLayout(int v) => _set('libraryLayout', v);

  int get gridColumns => _i('gridColumns', 2);
  set gridColumns(int v) => _set('gridColumns', v);

  /// 0 класичний, 1 вініл, 2 мінімалістичний
  int get playerLayout => _i('playerLayout', 0);
  set playerLayout(int v) => _set('playerLayout', v);

  /// 0 компактна, 1 звичайна, 2 вільна
  int get density => _i('density', 1);
  set density(int v) => _set('density', v);

  bool get showMiniPlayer => _b('showMiniPlayer', true);
  set showMiniPlayer(bool v) => _set('showMiniPlayer', v);

  // ---------- мова та джерела ----------
  /// 'system' | 'uk' | 'en'
  String get language => _s('language', 'system');
  set language(String v) => _set('language', v);

  String get jamendoClientId => _s('jamendoClientId', '');
  set jamendoClientId(String v) => _set('jamendoClientId', v);

  /// Скільки днів показувати в «Новинках» (0 = усі).
  int get releaseWindow => _i('releaseWindow', 90);
  set releaseWindow(int v) => _set('releaseWindow', v);

  // ---------- профіль ----------
  String get profileName => _s('profileName', '');
  set profileName(String v) => _set('profileName', v);

  String get profileBio => _s('profileBio', '');
  set profileBio(String v) => _set('profileBio', v);

  String get avatarEmoji => _s('avatarEmoji', '🎧');
  set avatarEmoji(String v) => _set('avatarEmoji', v);

  String get avatarPath => _s('avatarPath', '');
  set avatarPath(String v) => _set('avatarPath', v);

  void resetVisual() {
    for (final k in _visualKeys) {
      _p.remove(k);
    }
    notifyListeners();
  }
}
