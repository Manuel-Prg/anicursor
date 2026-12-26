import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ani_to_xcursor/features/converter/presentation/converter_provider.dart';
import 'package:ani_to_xcursor/shared/providers/settings_provider.dart';
import 'package:ani_to_xcursor/shared/services/system_info_service.dart';
import 'package:ani_to_xcursor/shared/widgets/glass_components.dart';

class AppShell extends ConsumerWidget {
  final Widget child;
  final String location;

  const AppShell({
    super.key,
    required this.child,
    required this.location,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 880;

    return GlassBackdrop(
      child: Row(
        children: [
          _GlassSidebar(
            location: location,
            compact: compact,
          ),
          Expanded(
            child: ClipRect(child: child),
          ),
        ],
      ),
    );
  }
}

class _GlassSidebar extends ConsumerWidget {
  final String location;
  final bool compact;

  const _GlassSidebar({
    required this.location,
    required this.compact,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final hasLoadedTheme = ref.watch(cursorThemeProvider) != null;
    final desktopName = SystemInfoService.desktopName;
    final settingsNotifier = ref.read(settingsProvider.notifier);

    final sidebarWidth = compact ? 76.0 : 224.0;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: sidebarWidth,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.white.withValues(alpha: 0.56),
            border: Border(
              right: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white.withValues(alpha: 0.8),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: 18,
              ),
              child: Column(
                crossAxisAlignment: compact
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  // Brand header
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 0 : 6,
                    ),
                    child: Row(
                      mainAxisAlignment: compact
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: primary.withValues(alpha: 0.30),
                            ),
                          ),
                          child: SvgPicture.asset(
                            isDark
                                ? 'assets/ani_xcursor_logo_v3.svg'
                                : 'assets/ani_xcursor_logo_light.svg',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AniCursor',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'ANI → XCursor',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  if (!compact)
                    Padding(
                      padding: const EdgeInsets.only(left: 10, bottom: 8),
                      child: Text(
                        'NAVEGACIÓN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.42),
                        ),
                      ),
                    ),

                  _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Inicio',
                    selected: location == '/',
                    compact: compact,
                    onTap: () => context.go('/'),
                  ),
                  const SizedBox(height: 6),
                  _NavItem(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Conversor',
                    selected: location == '/converter' ||
                        location == '/preview',
                    compact: compact,
                    showIndicator: hasLoadedTheme,
                    onTap: () {
                      if (hasLoadedTheme) {
                        context.go('/converter');
                      } else {
                        context.go('/');
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  _NavItem(
                    icon: Icons.palette_rounded,
                    label: 'Temas',
                    selected: location == '/installed-themes',
                    compact: compact,
                    onTap: () => context.go('/installed-themes'),
                  ),
                  const SizedBox(height: 6),
                  _NavItem(
                    icon: Icons.tune_rounded,
                    label: 'Ajustes',
                    selected: location == '/settings',
                    compact: compact,
                    onTap: () => context.go('/settings'),
                  ),

                  const Spacer(),

                  // Desktop environment pill
                  if (!compact) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.10 : 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: primary.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.6),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              desktopName,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.8),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Quick theme toggle
                  _SidebarThemeToggle(
                    isDark: isDark,
                    compact: compact,
                    onToggle: () {
                      settingsNotifier.updateThemeMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                      settingsNotifier.saveSettings();
                    },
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

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool compact;
  final bool showIndicator;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
    this.showIndicator = false,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final bgColor = widget.selected
        ? primary.withValues(alpha: isDark ? 0.22 : 0.14)
        : _hovered
            ? theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.06 : 0.05)
            : Colors.transparent;

    final borderColor = widget.selected
        ? primary.withValues(alpha: isDark ? 0.48 : 0.32)
        : Colors.transparent;

    final fgColor = widget.selected
        ? primary
        : theme.colorScheme.onSurface.withValues(alpha: _hovered ? 0.92 : 0.68);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 0 : 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: isDark ? 0.20 : 0.10),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: widget.compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Icon(widget.icon, size: 20, color: fgColor),
              if (!widget.compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: fgColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (widget.showIndicator)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarThemeToggle extends StatelessWidget {
  final bool isDark;
  final bool compact;
  final VoidCallback onToggle;

  const _SidebarThemeToggle({
    required this.isDark,
    required this.compact,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : 12,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
          child: Row(
            mainAxisAlignment: compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                size: 18,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
              ),
              if (!compact) ...[
                const SizedBox(width: 10),
                Text(
                  isDark ? 'Modo claro' : 'Modo oscuro',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
