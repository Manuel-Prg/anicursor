import 'package:path/path.dart' as p;

class StringUtils {
  /// Sanitiza un nombre de archivo para evitar problemas con comandos de sistema y xcursorgen
  static String sanitizeFilename(String name) {
    // Quitar la extensión si existe
    final base = p.basenameWithoutExtension(name);
    // Reemplazar espacios y caracteres especiales por guiones bajos
    return base.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  /// Limpia un nombre de carpeta o tema sin eliminar puntos como si fueran extensiones
  static String sanitizeThemeName(String name) {
    final cleaned = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return cleaned;
  }
}
