import 'dart:io';

import 'package:ani_to_xcursor/features/converter/data/sources/cursor_mapping_datasource.dart';
import 'package:ani_to_xcursor/features/converter/data/sources/theme_installation_datasource.dart';
import 'package:ani_to_xcursor/shared/services/system_info_service.dart';
import 'package:ani_to_xcursor/shared/utils/string_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('SystemInfoService.detectDesktopEnvironment', () {
    test('detects Niri from NIRI_SOCKET', () {
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'NIRI_SOCKET': '/run/user/1000/niri.sock'},
        ),
        DesktopEnvironment.niri,
      );
    });

    test('detects Hyprland from HYPRLAND_INSTANCE_SIGNATURE', () {
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'HYPRLAND_INSTANCE_SIGNATURE': 'abc123'},
        ),
        DesktopEnvironment.hyprland,
      );
    });

    test('detects Sway from SWAYSOCK', () {
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'SWAYSOCK': '/run/user/1000/sway-ipc.sock'},
        ),
        DesktopEnvironment.sway,
      );
    });

    test('detects desktop from XDG_CURRENT_DESKTOP', () {
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'XDG_CURRENT_DESKTOP': 'niri'},
        ),
        DesktopEnvironment.niri,
      );
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'XDG_CURRENT_DESKTOP': 'Hyprland'},
        ),
        DesktopEnvironment.hyprland,
      );
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'XDG_CURRENT_DESKTOP': 'sway'},
        ),
        DesktopEnvironment.sway,
      );
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'XDG_CURRENT_DESKTOP': 'KDE'},
        ),
        DesktopEnvironment.kde,
      );
      expect(
        SystemInfoService.detectDesktopEnvironment(
          env: {'XDG_CURRENT_DESKTOP': 'GNOME'},
        ),
        DesktopEnvironment.gnome,
      );
    });
  });

  group('StringUtils.sanitizeThemeName', () {
    test('cleans folder names without stripping dot suffixes', () {
      expect(
        StringUtils.sanitizeThemeName('  My Cool Cursor v1.2!  '),
        'my-cool-cursor-v1-2',
      );
      expect(
        StringUtils.sanitizeThemeName('Breeze_Dark (2026)'),
        'breeze-dark-2026',
      );
    });
  });

  group('CursorMappingDataSource aliases', () {
    test('includes wait, whats_this and size_* aliases', () {
      final tempDir = Directory.systemTemp.createTempSync('anicursor_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final names = [
        '03-Loading.ani',
        '04-Help.ani',
        '11-Vertical Resize.ani',
        '12-Horizontal Resize.ani',
        '13-Diagonal Resize 1.ani',
        '14-Diagonal Resize 2.ani',
        '15-Move.ani',
      ];
      for (final name in names) {
        File(p.join(tempDir.path, name)).writeAsStringSync('');
      }

      final mapping = CursorMappingDataSource().scanDirectory(tempDir.path);
      final byLinux = {for (final c in mapping) c.linuxName: c.aliases};

      expect(byLinux['watch'], contains('wait'));
      expect(byLinux['question_arrow'], contains('whats_this'));
      expect(byLinux['sb_v_double_arrow'], contains('size_ver'));
      expect(byLinux['sb_h_double_arrow'], contains('size_hor'));
      expect(byLinux['top_left_corner'], contains('size_fdiag'));
      expect(byLinux['top_right_corner'], contains('size_bdiag'));
      expect(byLinux['fleur'], contains('size_all'));
    });

    test('maps arbitrary author names via .inf and preserves unmatched .ani names', () {
      final tempDir = Directory.systemTemp.createTempSync('anicursor_custom_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      File(p.join(tempDir.path, 'install.inf')).writeAsStringSync('''
[Strings]
pointer = "mi_puntero_raro.ani"
busy    = "relojito_uwu.ani"
dgn1    = "diag_a.ani"
''');
      File(p.join(tempDir.path, 'mi_puntero_raro.ani')).writeAsStringSync('');
      File(p.join(tempDir.path, 'relojito_uwu.ani')).writeAsStringSync('');
      File(p.join(tempDir.path, 'diag_a.ani')).writeAsStringSync('');
      File(p.join(tempDir.path, 'Sparkle Extra!.ani')).writeAsStringSync('');

      final mapping = CursorMappingDataSource().scanDirectory(tempDir.path);
      final byWin = {for (final c in mapping) c.windowsName: c};

      expect(byWin['mi_puntero_raro.ani']?.linuxName, 'left_ptr');
      expect(byWin['relojito_uwu.ani']?.linuxName, 'watch');
      expect(byWin['relojito_uwu.ani']?.aliases, contains('wait'));
      expect(byWin['diag_a.ani']?.linuxName, 'top_left_corner');
      expect(byWin['diag_a.ani']?.aliases, contains('size_fdiag'));
      expect(byWin['Sparkle Extra!.ani']?.linuxName, 'sparkle_extra_');
    });
  });

  group('Config file helpers', () {
    test('upsertNiriCursorBlock updates existing block without duplicating', () {
      const config = '''
input {
    keyboard {}
}

cursor {
    xcursor-theme "Adwaita"
    xcursor-size 24
}
''';
      final updated = ThemeInstallationDataSource.upsertNiriCursorBlock(
        config,
        'MyTheme',
        32,
      );
      expect(updated, isNotNull);
      expect(RegExp(r'cursor\s*\{').allMatches(updated!).length, 1);
      expect(updated, contains('xcursor-theme "MyTheme"'));
      expect(updated, contains('xcursor-size 32'));
    });

    test('ensureNiriInclude does not duplicate include line', () {
      const base = 'input {}\n';
      final once = ThemeInstallationDataSource.ensureNiriInclude(base);
      final twice = ThemeInstallationDataSource.ensureNiriInclude(once);
      expect(RegExp(r'include "anicursor\.kdl"').allMatches(once).length, 1);
      expect(twice, once);
    });

    test('ensureHyprlandSource does not duplicate source line', () {
      const base = 'general {}\n';
      final once = ThemeInstallationDataSource.ensureHyprlandSource(
        base,
        sourcePath: '/home/user/.config/hypr/anicursor.conf',
      );
      final twice = ThemeInstallationDataSource.ensureHyprlandSource(
        once,
        sourcePath: '/home/user/.config/hypr/anicursor.conf',
      );
      expect(RegExp(r'anicursor\.conf').allMatches(once).length, 1);
      expect(twice, once);
    });
  });
}
