import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ani_to_xcursor/features/home/presentation/pages/home_page.dart';
import 'package:ani_to_xcursor/features/converter/presentation/pages/converter_page.dart';
import 'package:ani_to_xcursor/features/preview/presentation/pages/preview_page.dart';
import 'package:ani_to_xcursor/features/settings/presentation/pages/settings_page.dart';
import 'package:ani_to_xcursor/features/installed_themes/presentation/pages/installed_themes_page.dart';
import 'package:ani_to_xcursor/shared/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(
            location: state.uri.path,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/',
            name: 'home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomePage(),
            ),
          ),
          GoRoute(
            path: '/converter',
            name: 'converter',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ConverterPage(),
            ),
          ),
          GoRoute(
            path: '/preview',
            name: 'preview',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PreviewPage(),
            ),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsPage(),
            ),
          ),
          GoRoute(
            path: '/installed-themes',
            name: 'installed-themes',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: InstalledThemesPage(),
            ),
          ),
        ],
      ),
    ],
  );
});
