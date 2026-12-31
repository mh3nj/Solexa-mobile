import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum ThemeKind { dark, light }

class SolexaTheme {
  const SolexaTheme({
    required this.id,
    required this.name,
    required this.kind,
    required this.builtin,
    required this.source,
    required this.bgHex,
    required this.panelHex,
    required this.lineHex,
    required this.inkHex,
    required this.mutedHex,
    required this.accentHex,
    required this.okHex,
    required this.dangerHex,
  });

  final String id;
  final String name;
  final ThemeKind kind;
  final bool builtin;
  final String source;
  final String bgHex;
  final String panelHex;
  final String lineHex;
  final String inkHex;
  final String mutedHex;
  final String accentHex;
  final String okHex;
  final String dangerHex;

  Color get bg => parseHexColor(bgHex);
  Color get panel => parseHexColor(panelHex);
  Color get line => parseHexColor(lineHex);
  Color get ink => parseHexColor(inkHex);
  Color get muted => parseHexColor(mutedHex);
  Color get accent => parseHexColor(accentHex);
  Color get ok => parseHexColor(okHex);
  Color get danger => parseHexColor(dangerHex);
  Color get onAccent => parseHexColor(readableInkHex(accentHex));

  SolexaTheme copyWith({
    String? id,
    String? name,
    ThemeKind? kind,
    bool? builtin,
    String? source,
    String? bgHex,
    String? panelHex,
    String? lineHex,
    String? inkHex,
    String? mutedHex,
    String? accentHex,
    String? okHex,
    String? dangerHex,
  }) {
    return SolexaTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      builtin: builtin ?? this.builtin,
      source: source ?? this.source,
      bgHex: bgHex ?? this.bgHex,
      panelHex: panelHex ?? this.panelHex,
      lineHex: lineHex ?? this.lineHex,
      inkHex: inkHex ?? this.inkHex,
      mutedHex: mutedHex ?? this.mutedHex,
      accentHex: accentHex ?? this.accentHex,
      okHex: okHex ?? this.okHex,
      dangerHex: dangerHex ?? this.dangerHex,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind == ThemeKind.light ? 'light' : 'dark',
        'builtin': builtin,
        'source': source,
        'bg': bgHex,
        'panel': panelHex,
        'line': lineHex,
        'ink': inkHex,
        'muted': mutedHex,
        'accent': accentHex,
        'ok': okHex,
        'danger': dangerHex,
      };

  static SolexaTheme fromJson(Map<String, dynamic> map) {
    return SolexaTheme(
      id: (map['id'] as String?) ?? 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: (map['name'] as String?) ?? 'Untitled theme',
      kind: map['kind'] == 'light' ? ThemeKind.light : ThemeKind.dark,
      builtin: (map['builtin'] as bool?) ?? false,
      source: (map['source'] as String?) ?? 'Custom',
      bgHex: normalizeHex(map['bg'] as String? ?? '#12151b'),
      panelHex: normalizeHex(map['panel'] as String? ?? '#1a1f28'),
      lineHex: normalizeHex(map['line'] as String? ?? '#2a3140'),
      inkHex: normalizeHex(map['ink'] as String? ?? '#e7e9ee'),
      mutedHex: normalizeHex(map['muted'] as String? ?? '#8a93a6'),
      accentHex: normalizeHex(map['accent'] as String? ?? '#e3a857'),
      okHex: normalizeHex(map['ok'] as String? ?? '#4fd1c5'),
      dangerHex: normalizeHex(map['danger'] as String? ?? '#e1616b'),
    );
  }

  ThemeData toMaterialTheme() {
    final brightness = kind == ThemeKind.light ? Brightness.light : Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      cardColor: panel,
      dividerColor: line,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: onAccent,
        secondary: ok,
        onSecondary: parseHexColor(readableInkHex(okHex)),
        error: danger,
        onError: Colors.white,
        surface: panel,
        onSurface: ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: panel,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: panel,
        indicatorColor: accent.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: accent);
          }
          return IconThemeData(color: muted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? accent : muted,
          );
        }),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: ink),
        bodyMedium: TextStyle(color: ink),
        bodySmall: TextStyle(color: muted),
        titleLarge: TextStyle(color: ink, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w600),
        titleSmall: TextStyle(color: ink, fontWeight: FontWeight.w600),
      ),
    );
  }
}

const SolexaTheme solexaGraphiteTheme = SolexaTheme(
  id: 'solexa-graphite',
  name: 'SOLEXA Graphite',
  kind: ThemeKind.dark,
  builtin: true,
  source: 'SOLEXA Core',
  bgHex: '#12151b',
  panelHex: '#1a1f28',
  lineHex: '#2a3140',
  inkHex: '#e7e9ee',
  mutedHex: '#8a93a6',
  accentHex: '#e3a857',
  okHex: '#4fd1c5',
  dangerHex: '#e1616b',
);

final RegExp _hexPattern = RegExp(r'^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');

bool isValidHexColor(String value) => _hexPattern.hasMatch(value.trim());

String normalizeHex(String value) {
  final raw = value.trim();
  if (!raw.startsWith('#')) return raw;
  final digits = raw.substring(1).toLowerCase();
  if (digits.length == 3) {
    return '#${digits.split('').map((c) => '$c$c').join()}';
  }
  if (digits.length >= 6) {
    return '#${digits.substring(0, 6)}';
  }
  return raw;
}

Color parseHexColor(String hex) {
  final norm = normalizeHex(hex).replaceFirst('#', '');
  final parsed = int.tryParse(norm, radix: 16) ?? 0x12151b;
  return Color(0xFF000000 | parsed);
}

double relativeLuminance(String hex) {
  final c = parseHexColor(hex);
  double linear(double channel) =>
      channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

double contrastRatio(String hexA, String hexB) {
  final l1 = relativeLuminance(hexA);
  final l2 = relativeLuminance(hexB);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

String readableInkHex(String hex) => relativeLuminance(hex) > 0.42 ? '#12151b' : '#ffffff';

(SolexaTheme?, String?) parseThemeJson(String rawJson) {
  dynamic decoded;
  try {
    decoded = jsonDecode(rawJson);
  } catch (_) {
    return (null, 'Invalid JSON syntax.');
  }
  if (decoded is! Map<String, dynamic>) {
    return (null, 'Theme JSON must be an object.');
  }

  // Solexa 8-token JSON
  if (decoded['bg'] is String && decoded['panel'] is String && decoded['accent'] is String) {
    final keys = ['bg', 'panel', 'line', 'ink', 'muted', 'accent', 'ok', 'danger'];
    for (final k in keys) {
      final v = decoded[k];
      if (v is! String || !isValidHexColor(v)) {
        return (null, 'Token "$k" must be a valid hex color.');
      }
    }
    return (
      SolexaTheme.fromJson({
        ...decoded,
        'id': 'custom-${DateTime.now().millisecondsSinceEpoch}',
        'builtin': false,
        'source': 'Imported JSON',
      }),
      null
    );
  }

  // VS Code mh3nj-themes JSON
  if (decoded['colors'] is Map<String, dynamic>) {
    final colors = decoded['colors'] as Map<String, dynamic>;
    String pick(List<String> keys, String fallback) {
      for (final k in keys) {
        final v = colors[k];
        if (v is String && isValidHexColor(v)) {
          return normalizeHex(v);
        }
      }
      return fallback;
    }

    final rawBg = pick(['editor.background', 'sideBar.background'], '#12151b');
    final typeStr = (decoded['type'] as String?)?.toLowerCase();
    final kind = typeStr == 'light'
        ? ThemeKind.light
        : typeStr == 'dark'
            ? ThemeKind.dark
            : (relativeLuminance(rawBg) > 0.35 ? ThemeKind.light : ThemeKind.dark);

    final isLight = kind == ThemeKind.light;
    return (
      SolexaTheme(
        id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
        name: (decoded['name'] as String?)?.trim().isNotEmpty == true
            ? (decoded['name'] as String).trim()
            : 'Imported VS Code Theme',
        kind: kind,
        builtin: false,
        source: 'VS Code Import',
        bgHex: rawBg,
        panelHex: pick(['sideBar.background', 'panel.background'], isLight ? '#e6e1d8' : '#1a1f28'),
        lineHex: pick(['panel.border', 'sideBar.border'], isLight ? '#cfc7b9' : '#2a3140'),
        inkHex: pick(['editor.foreground', 'foreground'], isLight ? '#171108' : '#e7e9ee'),
        mutedHex: pick(['descriptionForeground', 'tab.inactiveForeground'], isLight ? '#423d35' : '#8a93a6'),
        accentHex: pick(['activityBarBadge.background', 'button.background', 'focusBorder'],
            isLight ? '#995d29' : '#e3a857'),
        okHex: pick(['charts.green', 'terminal.ansiGreen'], isLight ? '#148545' : '#4fd1c5'),
        dangerHex: pick(['errorForeground', 'charts.red'], isLight ? '#c3281d' : '#e1616b'),
      ),
      null
    );
  }

  return (null, 'Unrecognized theme JSON structure.');
}
