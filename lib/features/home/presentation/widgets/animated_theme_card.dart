import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:ani_to_xcursor/features/installed_themes/domain/models/installed_theme.dart';

class AnimatedThemeCard extends StatefulWidget {
  final InstalledTheme theme;
  final VoidCallback onApply;
  final VoidCallback onDelete;
  final bool isDeleting;
  final bool isApplying;
  final bool isActive;

  const AnimatedThemeCard({
    super.key,
    required this.theme,
    required this.onApply,
    required this.onDelete,
    this.isDeleting = false,
    this.isApplying = false,
    this.isActive = false,
  });

  @override
  State<AnimatedThemeCard> createState() => _AnimatedThemeCardState();
}

class _AnimatedThemeCardState extends State<AnimatedThemeCard>
    with SingleTickerProviderStateMixin {
  bool _hovering = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeData = Theme.of(context);
    final isDark = themeData.brightness == Brightness.dark;
    final colorScheme = themeData.colorScheme;

    return FadeTransition(
      opacity: _opacityAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        Colors.white.withValues(
                          alpha: _hovering ? 0.12 : (widget.isActive ? 0.10 : 0.07),
                        ),
                        Colors.white.withValues(
                          alpha: _hovering ? 0.05 : 0.03,
                        ),
                      ]
                    : [
                        Colors.white.withValues(
                          alpha: _hovering ? 0.90 : 0.74,
                        ),
                        Colors.white.withValues(
                          alpha: _hovering ? 0.68 : 0.48,
                        ),
                      ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: widget.isActive
                    ? colorScheme.primary.withValues(alpha: 0.65)
                    : _hovering
                        ? colorScheme.primary.withValues(alpha: 0.45)
                        : isDark
                            ? Colors.white.withValues(alpha: 0.10)
                            : Colors.white.withValues(alpha: 0.85),
                width: widget.isActive ? 1.8 : 1.2,
              ),
              boxShadow: [
                if (_hovering || widget.isActive)
                  BoxShadow(
                    color: colorScheme.primary.withValues(
                      alpha: isDark ? 0.24 : 0.14,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Preview Area (Simplified and Purer)
                Expanded(
                  child: Stack(
                    children: [
                      Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 86,
                          height: 86,
                          decoration: BoxDecoration(
                            color: _hovering
                                ? colorScheme.primary.withValues(alpha: 0.18)
                                : colorScheme.onSurface.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _hovering
                                  ? colorScheme.primary.withValues(alpha: 0.4)
                                  : colorScheme.onSurface.withValues(
                                      alpha: 0.1,
                                    ),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 300),
                              scale: _hovering ? 1.15 : 1.0,
                              curve: Curves.easeOutBack,
                              child: widget.theme.previewPath != null
                                  ? Image.file(
                                      File(widget.theme.previewPath!),
                                      width: 52,
                                      height: 52,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.medium,
                                      errorBuilder: (context, _, _) => Icon(
                                        Icons.mouse_outlined,
                                        size: 32,
                                        color: _hovering
                                            ? colorScheme.primary
                                            : colorScheme.onSurfaceVariant
                                                  .withValues(alpha: 0.4),
                                      ),
                                    )
                                  : Icon(
                                      Icons.mouse_outlined,
                                      size: 32,
                                      color: _hovering
                                          ? colorScheme.primary
                                          : colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.4),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      if (widget.isActive)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade700,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Activo',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (widget.theme.isSystem)
                        Positioned(
                          top: 18,
                          right: 18,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.05,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.lock_outline,
                              size: 14,
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Info & Actions Area
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurface.withValues(alpha: 0.03),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.theme.displayName ?? widget.theme.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: themeData.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.2,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.theme.cursorCount} cursores',
                        style: themeData.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: widget.isApplying
                                ? Center(
                                    child: SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  )
                                : widget.isActive
                                ? OutlinedButton.icon(
                                    onPressed: widget.onApply,
                                    icon: const Icon(Icons.check, size: 14),
                                    label: const Text(
                                      'Aplicado',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      foregroundColor: Colors.green,
                                      side: const BorderSide(
                                        color: Colors.green,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                  )
                                : FilledButton(
                                    onPressed: widget.onApply,
                                    style: FilledButton.styleFrom(
                                      minimumSize: Size.zero,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      backgroundColor: _hovering
                                          ? colorScheme.primary
                                          : colorScheme.primary.withValues(
                                              alpha: 0.1,
                                            ),
                                      foregroundColor: _hovering
                                          ? colorScheme.onPrimary
                                          : colorScheme.primary,
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'Aplicar',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                          ),
                          if (!widget.theme.isSystem) ...[
                            const SizedBox(width: 8),
                            widget.isDeleting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.red,
                                    ),
                                  )
                                : IconButton.filledTonal(
                                    onPressed: widget.onDelete,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.red.withValues(
                                        alpha: 0.1,
                                      ),
                                      foregroundColor: Colors.red.shade400,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    tooltip: 'Eliminar tema',
                                  ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
