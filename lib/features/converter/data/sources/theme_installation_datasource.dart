import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:ani_to_xcursor/shared/providers/settings_provider.dart';
import 'package:ani_to_xcursor/shared/services/system_info_service.dart';
import 'package:ani_to_xcursor/shared/services/logger_service.dart';

class ThemeInstallationDataSource {
  /// Crea los archivos de metadatos del tema
  Future<void> createThemeFile(String themeDir, String themeName) async {
    final content =
        '''
[Icon Theme]
Name=$themeName
Comment=$themeName cursor theme for Linux - converted with ANI to XCursor
Inherits=Adwaita,breeze,hicolor,core
Example=left_ptr
''';
    await File(p.join(themeDir, 'index.theme')).writeAsString(content);
    // Para compatibilidad con algunos sistemas, también creamos cursor.theme
    await File(p.join(themeDir, 'cursor.theme')).writeAsString(content);
  }

  Future<bool> themeExists(String themeName, bool systemInstall) async {
    final home = Platform.environment['HOME']!;
    final iconsDir = systemInstall
        ? '/usr/share/icons'
        : p.join(home, '.local', 'share', 'icons');
    final dest = p.join(iconsDir, themeName);
    return await Directory(dest).exists() || await Link(dest).exists();
  }

  /// Instala el tema en ~/.local/share/icons
  Future<bool> installTheme(
    String themeDir,
    String themeName,
    Settings settings, {
    SettingsNotifier? settingsNotifier,
  }) async {
    await LoggerService.log('Iniciando instalación del tema: $themeName');
    final home = Platform.environment['HOME']!;
    final iconsDir = settings.systemInstall
        ? '/usr/share/icons'
        : p.join(home, '.local', 'share', 'icons');
    final dest = p.join(iconsDir, themeName);

    bool success = true;
    final cursorsSrc = p.join(themeDir, 'cursors');
    final indexThemeSrc = p.join(themeDir, 'index.theme');

    if (settings.systemInstall) {
      final commands = [
        "rm -rf '$dest'",
        "mkdir -p '$dest'",
        "cp -a '$cursorsSrc' '$dest'",
        "cp -a '$indexThemeSrc' '$dest'",
        "chmod -R 755 '$dest'",
        "sync",
      ];

      final res = await Process.run('pkexec', [
        'sh',
        '-c',
        commands.join(' && '),
      ]);
      if (res.exitCode != 0) {
        await LoggerService.log(
          'Error en instalación de sistema (pkexec): ${res.stderr}',
          severity: LogSeverity.error,
        );
        success = false;
      }
    } else {
      // Instalación local
      try {
        // 1. Instalar en ~/.local/share/icons
        final dir = Directory(dest);
        final link = Link(dest);
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        } else if (await link.exists()) {
          await link.delete();
        }
        await Directory(dest).create(recursive: true);

        if (await Directory(cursorsSrc).exists()) {
          final res = await Process.run('cp', ['-a', cursorsSrc, dest]);
          if (res.exitCode != 0) success = false;
        }
        if (await File(indexThemeSrc).exists()) {
          final res = await Process.run('cp', ['-a', indexThemeSrc, dest]);
          if (res.exitCode != 0) success = false;
        }
        await Process.run('chmod', ['-R', '755', dest]);

        // 2. Instalar en ~/.icons para compatibilidad con Flatpak/X11
        final legacyIconsDir = p.join(home, '.icons');
        final legacyDest = p.join(legacyIconsDir, themeName);
        final legacyDir = Directory(legacyDest);
        final legacyLink = Link(legacyDest);

        if (await legacyDir.exists()) {
          await legacyDir.delete(recursive: true);
        } else if (await legacyLink.exists()) {
          await legacyLink.delete();
        }
        
        await Directory(legacyIconsDir).create(recursive: true);
        await Directory(legacyDest).create(recursive: true);

        if (await Directory(cursorsSrc).exists()) {
          final res = await Process.run('cp', ['-a', cursorsSrc, legacyDest]);
          if (res.exitCode != 0) success = false;
        }
        if (await File(indexThemeSrc).exists()) {
          final res = await Process.run('cp', ['-a', indexThemeSrc, legacyDest]);
          if (res.exitCode != 0) success = false;
        }
        await Process.run('chmod', ['-R', '755', legacyDest]);

        await Process.run('sync', []);
      } catch (e) {
        await LoggerService.log(
          'Error en instalación local: $e',
          severity: LogSeverity.error,
        );
        success = false;
      }
    }

    if (success && settings.autoApplyCursor) {
      await applyTheme(themeName, settingsNotifier: settingsNotifier);
    }

    return success;
  }

  Future<String?> getActiveSystemThemeName() async {
    final de = SystemInfoService.desktopEnvironment;
    try {
      if (de == DesktopEnvironment.niri) {
        final configDir = p.join(_xdgConfigHome(), 'niri');
        for (final fileName in ['anicursor.kdl', 'config.kdl']) {
          final file = File(p.join(configDir, fileName));
          if (await file.exists()) {
            final match = RegExp(
              r'^\s*xcursor-theme\s+"([^"]+)"',
              multiLine: true,
            ).firstMatch(await file.readAsString());
            if (match != null && match.group(1)!.isNotEmpty) {
              return match.group(1);
            }
          }
        }
      } else if (de == DesktopEnvironment.hyprland) {
        final file = File(p.join(_xdgConfigHome(), 'hypr', 'anicursor.conf'));
        if (await file.exists()) {
          final match = RegExp(
            r'^\s*env\s*=\s*XCURSOR_THEME\s*,\s*(.+)$',
            multiLine: true,
          ).firstMatch(await file.readAsString());
          if (match != null) {
            final val = match.group(1)!.trim();
            if (val.isNotEmpty) return val;
          }
        }
      } else if (de == DesktopEnvironment.gnome ||
          de == DesktopEnvironment.cinnamon) {
        final res = await Process.run('gsettings', [
          'get',
          'org.gnome.desktop.interface',
          'cursor-theme',
        ]);
        if (res.exitCode == 0) {
          var val = res.stdout.toString().trim();
          if (val.startsWith("'") && val.endsWith("'")) {
            val = val.substring(1, val.length - 1);
          }
          if (val.isNotEmpty) return val;
        }
      } else if (de == DesktopEnvironment.kde) {
        final home = Platform.environment['HOME'];
        if (home != null) {
          final file = File(p.join(home, '.config', 'kcminputrc'));
          if (await file.exists()) {
            final lines = await file.readAsLines();
            bool inMouse = false;
            for (final line in lines) {
              final trimmed = line.trim();
              if (trimmed == '[Mouse]') {
                inMouse = true;
              } else if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
                inMouse = false;
              }
              if (inMouse && trimmed.startsWith('cursorTheme=')) {
                final val = trimmed.substring(12).trim();
                if (val.isNotEmpty) return val;
              }
            }
          }
        }
      } else if (de == DesktopEnvironment.xfce) {
        final res = await Process.run('xfconf-query', [
          '-c',
          'xsettings',
          '-p',
          '/Gtk/CursorThemeName',
        ]);
        if (res.exitCode == 0) {
          final val = res.stdout.toString().trim();
          if (val.isNotEmpty) return val;
        }
      } else if (de == DesktopEnvironment.mate) {
        final res = await Process.run('gsettings', [
          'get',
          'org.mate.peripherals-mouse',
          'cursor-theme',
        ]);
        if (res.exitCode == 0) {
          var val = res.stdout.toString().trim();
          if (val.startsWith("'") && val.endsWith("'")) {
            val = val.substring(1, val.length - 1);
          }
          if (val.isNotEmpty) return val;
        }
      }
    } catch (_) {}

    try {
      final home = Platform.environment['HOME'];
      if (home != null) {
        final gtk3 = File(p.join(home, '.config', 'gtk-3.0', 'settings.ini'));
        if (await gtk3.exists()) {
          final lines = await gtk3.readAsLines();
          for (final line in lines) {
            if (line.trim().startsWith('gtk-cursor-theme-name=')) {
              final val = line.trim().substring(22).trim();
              if (val.isNotEmpty) return val;
            }
          }
        }
      }
    } catch (_) {}

    return null;
  }

  Future<bool> applyTheme(
    String themeName, {
    SettingsNotifier? settingsNotifier,
  }) async {
    final de = SystemInfoService.desktopEnvironment;
    await LoggerService.log('Intentando auto-aplicar tema en $de');

    // Intentar respaldar el tema original del sistema si aún no ha sido guardado
    if (settingsNotifier != null) {
      try {
        final currentTheme = await getActiveSystemThemeName();
        if (currentTheme != null && currentTheme != themeName) {
          await settingsNotifier.saveOriginalSystemCursorTheme(currentTheme);
        }
      } catch (_) {}
    }

    final activeSize = await _getActiveCursorSize();
    bool success = false;
    bool strictFailure = false;

    try {
      if (de == DesktopEnvironment.niri) {
        success = await _applyNiri(themeName, activeSize);
        if (!success) strictFailure = true;
        await _applyGsettings(themeName, activeSize);
      } else if (de == DesktopEnvironment.hyprland) {
        success = await _applyHyprland(themeName, activeSize);
        await _applyGsettings(themeName, activeSize);
      } else if (de == DesktopEnvironment.sway) {
        success = await _applySway(themeName, activeSize);
        await _applyGsettings(themeName, activeSize);
      } else if (de == DesktopEnvironment.gnome ||
          de == DesktopEnvironment.cinnamon) {
        success = await _applyGsettings(themeName, activeSize);
      } else if (de == DesktopEnvironment.kde) {
        // Intentar usar el comando oficial plasma-apply-cursortheme
        final resApply = await Process.run('plasma-apply-cursortheme', [themeName]);
        success = resApply.exitCode == 0;

        if (!success) {
          // En KDE a veces hay que probar con kwriteconfig5 o 6 (Fallback)
          final writeConfigCmd = await _getKdeWriteConfigCmd();
          final res1 = await Process.run(writeConfigCmd, [
            '--file',
            'kcminputrc',
            '--group',
            'Mouse',
            '--key',
            'cursorTheme',
            themeName,
          ]);
          success = res1.exitCode == 0;

          // Intentar recargar KWin para que tome el cambio (Wayland/X11)
          await Process.run('dbus-send', [
            '--type=method_call',
            '--dest=org.kde.KWin',
            '/KWin',
            'org.kde.KWin.reconfigure',
          ]);

          // Fallback para Plasma 5/6 si el anterior no tiene efecto inmediato en aplicaciones GTK
          await Process.run('dbus-send', [
            '--type=method_call',
            '--dest=org.kde.GtkConfig',
            '/GtkConfig',
            'org.kde.GtkConfig.setCursorTheme',
            'string:$themeName',
          ]);
        }
      } else if (de == DesktopEnvironment.xfce) {
        final res1 = await Process.run('xfconf-query', [
          '-c',
          'xsettings',
          '-p',
          '/Gtk/CursorThemeName',
          '-s',
          themeName,
        ]);
        success = res1.exitCode == 0;
      } else if (de == DesktopEnvironment.mate) {
        final res1 = await Process.run('gsettings', [
          'set',
          'org.mate.peripherals-mouse',
          'cursor-theme',
          themeName,
        ]);
        success = res1.exitCode == 0;
      } else {
        // Entorno genérico GTK/X11: intentar gsettings
        success = await _applyGsettings(themeName, activeSize);
      }

      if (strictFailure) {
        await LoggerService.log(
          'Fallo al aplicar tema en $de (validación rechazada y cambios revertidos)',
          severity: LogSeverity.error,
        );
        return false;
      }

      // Sincronizar configuraciones globales de forma incondicional para mayor robustez
      await cleanupGhostDefaultFolders();
      await _updateGtkSettings(themeName, activeSize);
      await _updateXResources(themeName, activeSize);

      if (success) {
        await LoggerService.log(
          'Tema aplicado con éxito en $de (o mediante comandos directos)',
        );
      } else {
        await LoggerService.log(
          'Fallo al auto-aplicar en $de tras intentar fallbacks, pero se actualizaron configuraciones globales',
          severity: LogSeverity.warning,
        );
        // Retornamos true si pudimos escribir las configuraciones globales, ya que eso suele ser suficiente
        success = true;
      }
    } catch (e) {
      await LoggerService.log(
        'Error aplicando tema: $e',
        severity: LogSeverity.error,
      );
    }
    return success;
  }

  String _xdgConfigHome() {
    final xdg = Platform.environment['XDG_CONFIG_HOME']?.trim() ?? '';
    if (xdg.isNotEmpty) return xdg;
    final home = Platform.environment['HOME'] ?? '';
    return p.join(home, '.config');
  }

  Future<void> _backupConfigFile(File file) async {
    if (!await file.exists()) return;
    final backupPath = '${file.path}.anicursor.bak';
    try {
      await file.copy(backupPath);
      await LoggerService.log('Respaldo creado en: $backupPath');
    } catch (e) {
      await LoggerService.log(
        'No se pudo crear respaldo de ${file.path}: $e',
        severity: LogSeverity.warning,
      );
    }
  }

  static String escapeKdlString(String value) {
    return value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  }

  static String buildNiriCursorConfig(String themeName, int size) {
    final escaped = escapeKdlString(themeName);
    return '''
// Generado automáticamente por AniCursor
cursor {
    xcursor-theme "$escaped"
    xcursor-size $size
}
''';
  }

  static String? upsertNiriCursorBlock(
    String content,
    String themeName,
    int size,
  ) {
    final escaped = escapeKdlString(themeName);
    final lines = content.split('\n');
    int startIdx = -1;
    int braceDepth = 0;
    int endIdx = -1;

    for (int i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trimLeft();
      if (trimmed.startsWith('//')) continue;

      if (startIdx == -1) {
        if (RegExp(r'^cursor\s*\{').hasMatch(trimmed)) {
          startIdx = i;
          braceDepth = '{'.allMatches(lines[i]).length -
              '}'.allMatches(lines[i]).length;
          if (braceDepth <= 0) {
            endIdx = i;
            break;
          }
        }
      } else {
        braceDepth +=
            '{'.allMatches(lines[i]).length - '}'.allMatches(lines[i]).length;
        if (braceDepth <= 0) {
          endIdx = i;
          break;
        }
      }
    }

    if (startIdx == -1 || endIdx == -1) return null;

    if (startIdx == endIdx) {
      final updatedBlock = '''cursor {
    xcursor-theme "$escaped"
    xcursor-size $size
}''';
      final resultLines = List<String>.from(lines);
      resultLines[startIdx] = updatedBlock;
      return resultLines.join('\n');
    }

    bool updatedTheme = false;
    bool updatedSize = false;
    final resultLines = List<String>.from(lines);

    for (int i = startIdx + 1; i < endIdx; i++) {
      final trimmed = resultLines[i].trimLeft();
      if (trimmed.startsWith('//')) continue;
      final indent = resultLines[i].substring(
        0,
        resultLines[i].length - trimmed.length,
      );

      if (RegExp(r'^xcursor-theme\b').hasMatch(trimmed)) {
        resultLines[i] = '${indent}xcursor-theme "$escaped"';
        updatedTheme = true;
      } else if (RegExp(r'^xcursor-size\b').hasMatch(trimmed)) {
        resultLines[i] = '${indent}xcursor-size $size';
        updatedSize = true;
      }
    }

    final toInsert = <String>[];
    if (!updatedTheme) toInsert.add('    xcursor-theme "$escaped"');
    if (!updatedSize) toInsert.add('    xcursor-size $size');
    if (toInsert.isNotEmpty) {
      resultLines.insertAll(endIdx, toInsert);
    }

    return resultLines.join('\n');
  }

  static String ensureNiriInclude(
    String content, {
    String includeFile = 'anicursor.kdl',
  }) {
    final includePattern = RegExp(
      r'^\s*include\s+"(?:\./)?' + RegExp.escape(includeFile) + r'"',
      multiLine: true,
    );
    final hasInclude = content.split('\n').any((line) {
      final trimmed = line.trimLeft();
      return !trimmed.startsWith('//') && includePattern.hasMatch(line);
    });
    if (hasInclude) return content;

    final separator = content.isEmpty || content.endsWith('\n') ? '' : '\n';
    return '$content$separator\n// AniCursor\ninclude "$includeFile"\n';
  }

  static String buildHyprlandCursorConfig(String themeName, int size) {
    return '''
# Generado automáticamente por AniCursor
env = XCURSOR_THEME,$themeName
env = XCURSOR_SIZE,$size
env = HYPRCURSOR_THEME,$themeName
env = HYPRCURSOR_SIZE,$size
exec-once = hyprctl setcursor $themeName $size
''';
  }

  static String ensureHyprlandSource(
    String content, {
    String sourcePath = '~/.config/hypr/anicursor.conf',
  }) {
    final sourcePattern = RegExp(
      r'^\s*source\s*=\s*.*anicursor\.conf\s*$',
      multiLine: true,
    );
    final hasSource = content.split('\n').any((line) {
      final trimmed = line.trimLeft();
      return !trimmed.startsWith('#') && sourcePattern.hasMatch(line);
    });
    if (hasSource) return content;

    final separator = content.isEmpty || content.endsWith('\n') ? '' : '\n';
    return '$content$separator\n# AniCursor\nsource = $sourcePath\n';
  }

  Future<bool> _applyGsettings(String themeName, int size) async {
    bool themeOk = false;
    try {
      final resTheme = await Process.run('gsettings', [
        'set',
        'org.gnome.desktop.interface',
        'cursor-theme',
        themeName,
      ]);
      themeOk = resTheme.exitCode == 0;

      final resSize = await Process.run('gsettings', [
        'set',
        'org.gnome.desktop.interface',
        'cursor-size',
        '$size',
      ]);
      if (resSize.exitCode != 0) {
        await LoggerService.log(
          'No se pudo actualizar gsettings cursor-size: ${resSize.stderr}',
          severity: LogSeverity.warning,
        );
      }
    } catch (e) {
      await LoggerService.log(
        'Error ejecutando gsettings: $e',
        severity: LogSeverity.warning,
      );
    }

    if (!themeOk) {
      try {
        final resDconf = await Process.run('dconf', [
          'write',
          '/org/gnome/desktop/interface/cursor-theme',
          "'$themeName'",
        ]);
        themeOk = resDconf.exitCode == 0;
      } catch (_) {}
    }

    return themeOk;
  }

  Future<bool> _applyNiri(String themeName, int size) async {
    final niriDir = p.join(_xdgConfigHome(), 'niri');
    final configFile = File(p.join(niriDir, 'config.kdl'));
    final includeFile = File(p.join(niriDir, 'anicursor.kdl'));

    final configExisted = await configFile.exists();
    final originalConfig = configExisted ? await configFile.readAsString() : null;
    final includeExisted = await includeFile.exists();
    final originalInclude =
        includeExisted ? await includeFile.readAsString() : null;

    try {
      await Directory(niriDir).create(recursive: true);

      if (configExisted) {
        await _backupConfigFile(configFile);
      }
      if (includeExisted) {
        await _backupConfigFile(includeFile);
      }

      final currentConfig = originalConfig ?? '';
      final hasAniInclude = currentConfig.split('\n').any((line) {
        final trimmed = line.trimLeft();
        return !trimmed.startsWith('//') &&
            RegExp(r'^\s*include\s+"(?:\./)?anicursor\.kdl"').hasMatch(line);
      });

      final updatedInline = hasAniInclude
          ? null
          : upsertNiriCursorBlock(currentConfig, themeName, size);

      if (updatedInline != null) {
        await configFile.writeAsString(updatedInline);
        await LoggerService.log(
          'Bloque cursor actualizado en ${configFile.path}',
        );
      } else {
        await includeFile.writeAsString(
          buildNiriCursorConfig(themeName, size),
        );
        final updatedConfig = ensureNiriInclude(currentConfig);
        if (updatedConfig != currentConfig || !configExisted) {
          await configFile.writeAsString(updatedConfig);
        }
        await LoggerService.log(
          'Configuración de cursor guardada en ${includeFile.path} e incluida desde ${configFile.path}',
        );
      }

      // Validar configuración con niri validate
      try {
        final validateRes = await Process.run('niri', [
          'validate',
          '-c',
          configFile.path,
        ]);
        if (validateRes.exitCode != 0) {
          await LoggerService.log(
            'niri validate falló (${validateRes.exitCode}): ${validateRes.stderr}',
            severity: LogSeverity.error,
          );
          // Revertir cambios
          if (configExisted && originalConfig != null) {
            await configFile.writeAsString(originalConfig);
          } else if (await configFile.exists()) {
            await configFile.delete();
          }
          if (includeExisted && originalInclude != null) {
            await includeFile.writeAsString(originalInclude);
          } else if (await includeFile.exists()) {
            await includeFile.delete();
          }
          return false;
        }
        await LoggerService.log('niri validate completado sin errores');
      } on ProcessException catch (e) {
        await LoggerService.log(
          'niri no está disponible para validar: $e',
          severity: LogSeverity.warning,
        );
      }

      return true;
    } catch (e) {
      await LoggerService.log(
        'Error aplicando configuración de Niri: $e',
        severity: LogSeverity.error,
      );
      return false;
    }
  }

  Future<bool> _applyHyprland(String themeName, int size) async {
    bool liveOk = false;
    try {
      final res = await Process.run('hyprctl', [
        'setcursor',
        themeName,
        '$size',
      ]);
      liveOk = res.exitCode == 0;
      if (!liveOk) {
        await LoggerService.log(
          'hyprctl setcursor falló (${res.exitCode}): ${res.stderr}',
          severity: LogSeverity.warning,
        );
      }
    } catch (e) {
      await LoggerService.log(
        'Error ejecutando hyprctl: $e',
        severity: LogSeverity.warning,
      );
    }

    bool persistOk = false;
    try {
      final hyprDir = p.join(_xdgConfigHome(), 'hypr');
      final mainConfig = File(p.join(hyprDir, 'hyprland.conf'));
      final cursorConfig = File(p.join(hyprDir, 'anicursor.conf'));

      await Directory(hyprDir).create(recursive: true);
      if (await cursorConfig.exists()) {
        await _backupConfigFile(cursorConfig);
      }
      await cursorConfig.writeAsString(
        buildHyprlandCursorConfig(themeName, size),
      );

      if (await mainConfig.exists()) {
        await _backupConfigFile(mainConfig);
        final original = await mainConfig.readAsString();
        final updated = ensureHyprlandSource(
          original,
          sourcePath: cursorConfig.path,
        );
        if (updated != original) {
          await mainConfig.writeAsString(updated);
        }
        await LoggerService.log(
          'Configuración persistida en ${cursorConfig.path} e incluida en ${mainConfig.path}',
        );
      } else {
        await LoggerService.log(
          'Configuración escrita en ${cursorConfig.path}; no se encontró ${mainConfig.path}',
          severity: LogSeverity.warning,
        );
      }
      persistOk = true;
    } catch (e) {
      await LoggerService.log(
        'Error persistiendo configuración en Hyprland: $e',
        severity: LogSeverity.warning,
      );
    }

    return liveOk || persistOk;
  }

  Future<bool> _applySway(String themeName, int size) async {
    try {
      final res = await Process.run('swaymsg', [
        'seat',
        'seat0',
        'xcursor_theme',
        themeName,
        '$size',
      ]);
      if (res.exitCode != 0) {
        await LoggerService.log(
          'swaymsg falló (${res.exitCode}): ${res.stderr}',
          severity: LogSeverity.warning,
        );
        return false;
      }
      return true;
    } catch (e) {
      await LoggerService.log(
        'Error ejecutando swaymsg: $e',
        severity: LogSeverity.warning,
      );
      return false;
    }
  }

  Future<int> _getActiveCursorSize() async {
    // 1. Intentar con gsettings (GNOME/Cinnamon/MATE/etc)
    try {
      final res = await Process.run('gsettings', [
        'get',
        'org.gnome.desktop.interface',
        'cursor-size',
      ]);
      if (res.exitCode == 0) {
        final val = int.tryParse(res.stdout.toString().trim());
        if (val != null && val > 0) return val;
      }
    } catch (_) {}

    // 2. Intentar con kcminputrc (KDE)
    try {
      final home = Platform.environment['HOME'];
      if (home != null) {
        final file = File(p.join(home, '.config', 'kcminputrc'));
        if (await file.exists()) {
          final lines = await file.readAsLines();
          bool inMouse = false;
          for (final line in lines) {
            final trimmed = line.trim();
            if (trimmed == '[Mouse]') {
              inMouse = true;
            } else if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
              inMouse = false;
            }
            if (inMouse && trimmed.startsWith('cursorSize=')) {
              final val = int.tryParse(trimmed.substring(11).trim());
              if (val != null && val > 0) return val;
            }
          }
        }
      }
    } catch (_) {}

    // 3. Fallback por defecto a 24
    return 24;
  }

  Future<void> cleanupGhostDefaultFolders() async {
    final home = Platform.environment['HOME'];
    if (home == null) return;
    try {
      final paths = [
        p.join(home, '.local', 'share', 'icons', 'default'),
        p.join(home, '.icons', 'default'),
        p.join(home, '.local', 'share', 'icons', 'cursors'),
        p.join(home, '.icons', 'cursors'),
        p.join(home, '.local', 'share', 'icons', 'index.theme'),
        p.join(home, '.icons', 'index.theme'),
      ];
      for (final path in paths) {
        final file = File(path);
        final dir = Directory(path);
        if (await file.exists()) {
          await file.delete();
        } else if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
    } catch (e) {
      await LoggerService.log(
        'Error limpiando carpetas fantasma por defecto: $e',
        severity: LogSeverity.warning,
      );
    }
  }

  Future<void> _updateGtkSettings(String themeName, int size) async {
    final home = Platform.environment['HOME'];
    if (home == null) return;

    final paths = [
      p.join(home, '.config', 'gtk-3.0', 'settings.ini'),
      p.join(home, '.config', 'gtk-4.0', 'settings.ini'),
    ];

    for (final path in paths) {
      try {
        final file = File(path);
        if (!await file.exists()) {
          await file.create(recursive: true);
          await file.writeAsString(
            '[Settings]\ngtk-cursor-theme-name=$themeName\ngtk-cursor-theme-size=$size\n',
          );
          await LoggerService.log(
            'Creado nuevo archivo de configuración GTK en $path ($themeName, $size)',
          );
          continue;
        }

        await _backupConfigFile(file);
        final lines = await file.readAsLines();
        bool foundSettings = false;
        bool themeUpdated = false;
        bool sizeUpdated = false;

        for (int i = 0; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line == '[Settings]') {
            foundSettings = true;
          }
          if (line.startsWith('gtk-cursor-theme-name=')) {
            lines[i] = 'gtk-cursor-theme-name=$themeName';
            themeUpdated = true;
          }
          if (line.startsWith('gtk-cursor-theme-size=')) {
            lines[i] = 'gtk-cursor-theme-size=$size';
            sizeUpdated = true;
          }
        }

        if (!themeUpdated) {
          if (foundSettings) {
            final index = lines.indexOf('[Settings]');
            lines.insert(index + 1, 'gtk-cursor-theme-name=$themeName');
          } else {
            if (lines.isNotEmpty && lines.last.isNotEmpty) {
              lines.add('');
            }
            lines.add('[Settings]');
            lines.add('gtk-cursor-theme-name=$themeName');
          }
        }

        // Recalcular índice si insertamos
        bool hasSettingsAfterInsert = lines.contains('[Settings]');
        int settingsIndex = lines.indexOf('[Settings]');

        if (!sizeUpdated) {
          if (hasSettingsAfterInsert) {
            lines.insert(settingsIndex + 1, 'gtk-cursor-theme-size=$size');
          } else {
            lines.add('gtk-cursor-theme-size=$size');
          }
        }

        await file.writeAsString('${lines.join('\n')}\n');
        await LoggerService.log(
          'Actualizado archivo de configuración GTK en $path ($themeName, $size)',
        );
      } catch (e) {
        await LoggerService.log(
          'Error actualizando configuración GTK en $path: $e',
          severity: LogSeverity.warning,
        );
      }
    }
  }

  Future<void> _updateXResources(String themeName, int size) async {
    final home = Platform.environment['HOME'];
    if (home == null) return;

    final files = [
      File(p.join(home, '.Xresources')),
      File(p.join(home, '.Xdefaults')),
    ];

    for (final file in files) {
      try {
        if (!await file.exists()) {
          await file.create();
          await file.writeAsString(
            'Xcursor.theme: $themeName\nXcursor.size: $size\n',
          );
          await LoggerService.log(
            'Creado nuevo archivo Xresources en ${file.path} ($themeName, $size)',
          );
          continue;
        }

        await _backupConfigFile(file);
        final lines = await file.readAsLines();
        bool themeUpdated = false;
        bool sizeUpdated = false;

        for (int i = 0; i < lines.length; i++) {
          final line = lines[i].trim();
          final lowerLine = line.toLowerCase();
          if (RegExp(r'^xcursor\.theme\s*:').hasMatch(lowerLine)) {
            lines[i] = 'Xcursor.theme: $themeName';
            themeUpdated = true;
          } else if (RegExp(r'^xcursor\.size\s*:').hasMatch(lowerLine)) {
            lines[i] = 'Xcursor.size: $size';
            sizeUpdated = true;
          }
        }

        if (!themeUpdated) {
          lines.add('Xcursor.theme: $themeName');
        }
        if (!sizeUpdated) {
          lines.add('Xcursor.size: $size');
        }

        await file.writeAsString('${lines.join('\n')}\n');
        await LoggerService.log(
          'Actualizado archivo Xresources en ${file.path} ($themeName, $size)',
        );
      } catch (e) {
        await LoggerService.log(
          'Error actualizando Xresources en ${file.path}: $e',
          severity: LogSeverity.warning,
        );
      }
    }

    // Ejecutar xrdb para aplicar cambios en X11/XWayland inmediatamente si está disponible
    try {
      final res = await Process.run('xrdb', ['-merge', p.join(home, '.Xresources')]);
      if (res.exitCode == 0) {
        await LoggerService.log('Comando xrdb ejecutado con éxito para aplicar cambios en X11');
      } else {
        await LoggerService.log(
          'El comando xrdb falló con código ${res.exitCode}: ${res.stderr}',
          severity: LogSeverity.warning,
        );
      }
    } catch (e) {
      await LoggerService.log(
        'El comando xrdb no está disponible o falló: $e',
        severity: LogSeverity.warning,
      );
    }
  }

  Future<String> _getKdeWriteConfigCmd() async {
    // Verificar si existe kwriteconfig6 (Plasma 6)
    final check6 = await Process.run('which', ['kwriteconfig6']);
    if (check6.exitCode == 0) return 'kwriteconfig6';
    return 'kwriteconfig5';
  }
}
