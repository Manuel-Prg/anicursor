import 'dart:ui';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ani_to_xcursor/shared/theme/design_system.dart';
import 'package:ani_to_xcursor/shared/theme/components.dart';

class DropZone extends StatefulWidget {
  final Function(List<String>) onFilesDropped;

  const DropZone({required this.onFilesDropped, super.key});

  @override
  State<DropZone> createState() => _DropZoneState();
}

class _DropZoneState extends State<DropZone> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final accent = Color.lerp(primary, const Color(0xFF06B6D4), 0.6)!;

    return DropTarget(
      onDragEntered: (_) => setState(() => _hovering = true),
      onDragExited: (_) => setState(() => _hovering = false),
      onDragDone: (detail) =>
          widget.onFilesDropped(detail.files.map((f) => f.path).toList()),
      child: AnimatedScale(
        duration: AnimationTokens.normal,
        curve: AnimationTokens.easeOutBack,
        scale: _hovering ? 1.025 : 1.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: AnimatedContainer(
              duration: AnimationTokens.normal,
              width: 560,
              height: 270,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _hovering
                      ? [
                          primary.withValues(alpha: isDark ? 0.22 : 0.16),
                          accent.withValues(alpha: isDark ? 0.12 : 0.10),
                        ]
                      : [
                          isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.78),
                          isDark
                              ? Colors.white.withValues(alpha: 0.03)
                              : Colors.white.withValues(alpha: 0.50),
                        ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: _hovering
                      ? primary.withValues(alpha: 0.75)
                      : isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.90),
                  width: _hovering ? 2.0 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _hovering
                        ? primary.withValues(alpha: isDark ? 0.32 : 0.22)
                        : Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                    blurRadius: _hovering ? 42 : 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: AnimationTokens.normal,
                    padding: const EdgeInsets.all(SpacingTokens.lg),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          primary.withValues(alpha: _hovering ? 0.30 : 0.14),
                          accent.withValues(alpha: _hovering ? 0.22 : 0.08),
                        ],
                      ),
                      border: Border.all(
                        color: primary.withValues(alpha: _hovering ? 0.55 : 0.25),
                        width: 1.5,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: AnimationTokens.fast,
                      child: Icon(
                        _hovering
                            ? Icons.download_rounded
                            : Icons.drive_folder_upload_rounded,
                        key: ValueKey(_hovering),
                        size: 56,
                        color: _hovering
                            ? primary
                            : primary.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                  const SizedBox(height: SpacingTokens.lg),
                  AnimatedSwitcher(
                    duration: AnimationTokens.fast,
                    child: Text(
                      _hovering
                          ? '¡Suelta la carpeta para empezar!'
                          : 'Arrastra tu carpeta de cursores aquí',
                      key: ValueKey(_hovering),
                      style: AppTextStyles.h4(
                        color: _hovering
                            ? primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'o usa el botón inferior para explorar',
                    style: AppTextStyles.body(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: SpacingTokens.md),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FormatPill(label: '.ani', color: primary),
                      const SizedBox(width: 8),
                      _FormatPill(label: '.cur', color: accent),
                      const SizedBox(width: 8),
                      _FormatPill(
                        label: '.inf',
                        color: const Color(0xFF10B981),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormatPill extends StatelessWidget {
  final String label;
  final Color color;

  const _FormatPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
