import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/cards/presentation/cards_screen.dart';
import '../features/onboarding/presentation/welcome_screen.dart';
import '../features/parent_settings/presentation/parent_settings_screen.dart';
import '../features/paywall/presentation/paywall_screen.dart';
import '../features/quest_map/presentation/quest_map_screen.dart';
import '../features/quest_map/presentation/realm_screen.dart';
import '../features/reward/presentation/reward_screen.dart';
import '../features/story_player/presentation/chapter_player_screen.dart';
import 'app_shell.dart';
import 'app_state.dart';
import 'routes.dart';

const String _splash = '/splash';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(childrenProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.quests,
    refreshListenable: refresh,
    redirect: (context, state) {
      final children = ref.read(childrenProvider);
      final location = state.uri.path;
      if (!children.hasValue) return location == _splash ? null : _splash;
      final hasChild = children.requireValue.isNotEmpty;
      if (!hasChild) return location == Routes.welcome ? null : Routes.welcome;
      final adding = state.uri.queryParameters['add'] == '1';
      if (location == _splash || (location == Routes.welcome && !adding)) return Routes.quests;
      return null;
    },
    routes: [
      GoRoute(path: _splash, builder: (context, state) => const _SplashScreen()),
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => WelcomeScreen(addingChild: state.uri.queryParameters['add'] == '1'),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.quests, builder: (context, state) => const QuestMapScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.cards, builder: (context, state) => const CardsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.parent, builder: (context, state) => const ParentSettingsScreen())],
          ),
        ],
      ),
      GoRoute(
        path: '/realm/:id',
        builder: (context, state) => RealmScreen(realmId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chapter/:id',
        builder: (context, state) => ChapterPlayerScreen(chapterId: state.pathParameters['id']!),
      ),
      GoRoute(path: Routes.reward, builder: (context, state) => const RewardScreen()),
      GoRoute(
        path: '/paywall',
        builder: (context, state) => PaywallScreen(realmId: state.uri.queryParameters['realm']),
      ),
    ],
  );

  // Leaving the parent area by any route locks it, so a child can never
  // wander back in unasked.
  void lockOutsideParentArea() {
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (path == Routes.parent || path == Routes.welcome) return;
    // Route changes can be reported while the router is building, when
    // providers must not change; lock straight after instead.
    scheduleMicrotask(() {
      final now = router.routerDelegate.currentConfiguration.uri.path;
      if (now != Routes.parent && now != Routes.welcome) ref.read(parentGateProvider.notifier).lock();
    });
  }

  router.routerDelegate.addListener(lockOutsideParentArea);
  ref.onDispose(() {
    router.routerDelegate.removeListener(lockOutsideParentArea);
    router.dispose();
  });
  return router;
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
