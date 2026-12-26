import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ani_to_xcursor/features/home/presentation/home_provider.dart';
import 'package:ani_to_xcursor/features/home/presentation/widgets/dependency_missing_card.dart';
import 'package:ani_to_xcursor/features/home/presentation/widgets/drop_zone.dart';
import 'package:ani_to_xcursor/features/home/presentation/widgets/social_footer.dart';
import 'package:ani_to_xcursor/features/converter/presentation/converter_provider.dart';
import 'package:ani_to_xcursor/shared/providers/dependency_provider.dart';
import 'package:ani_to_xcursor/shared/providers/settings_provider.dart';
import 'package:ani_to_xcursor/shared/theme/design_system.dart';
import 'package:ani_to_xcursor/shared/theme/components.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final deps = ref.watch(dependencyProvider);
    final settings = ref.watch(settingsProvider).current;
    final homeActions = ref.read(homeActionsProvider);

    // Mostrar onboarding si es la primera vez
    if (settings.showedOnboarding != true) {
      homeActions.handleOnboarding(context);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SizedBox.expand(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SpacingTokens.xxxl,
              vertical: SpacingTokens.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo con aura luminosa
                    AppAnimationStyles.fadeAnimation(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              theme.colorScheme.primary.withValues(
                                alpha: isLight ? 0.18 : 0.28,
                              ),
                              theme.colorScheme.primary.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                        child: Hero(
                          tag: 'logo',
                          child: SvgPicture.asset(
                            isLight
                                ? 'assets/ani_xcursor_logo_light.svg'
                                : 'assets/ani_xcursor_logo_v3.svg',
                            width: 108,
                            height: 108,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SpacingTokens.sm),
                    AppAnimationStyles.slideAnimation(
                      child: ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            Color.lerp(
                              theme.colorScheme.primary,
                              const Color(0xFF06B6D4),
                              0.75,
                            )!,
                          ],
                        ).createShader(bounds),
                        child: Text(
                          'AniCursor',
                          style: AppTextStyles.h1(color: Colors.white).copyWith(
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SpacingTokens.sm),
                    AppAnimationStyles.slideAnimation(
                      child: Text(
                        'Convierte cursores animados de Windows al formato XCursor de Linux',
                        style: AppTextStyles.bodyLarge(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.68,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: SpacingTokens.xl),

                    if (deps.status == DependencyStatus.checking)
                      AppAnimationStyles.fadeAnimation(
                        child: const CircularProgressIndicator(strokeWidth: 3),
                      )
                    else if (deps.status == DependencyStatus.missing)
                      DependencyMissingCard(deps: deps)
                    else ...[
                      DropZone(
                        onFilesDropped: (paths) {
                          ref
                              .read(cursorThemeProvider.notifier)
                              .scanDirectory(paths.first);
                          context.push('/converter');
                        },
                      ),
                      const SizedBox(height: 28),
                      AppAnimationStyles.slideAnimation(
                        begin: const Offset(0, 0.1),
                        child: FilledButton.icon(
                          onPressed: () =>
                              homeActions.selectFolderAndConvert(context),
                          icon: const Icon(Icons.folder_open),
                          label: const Text('Seleccionar carpeta'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: SpacingTokens.xxxl),
                    // ─── Footer social links ──────────────────────────────────
                    const SocialFooter(),
                    const SizedBox(height: SpacingTokens.lg),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
