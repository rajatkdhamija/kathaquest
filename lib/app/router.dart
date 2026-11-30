import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/cards/presentation/cards_screen.dart';
import '../features/parent_settings/presentation/parent_settings_screen.dart';
import '../features/quest_map/presentation/quest_map_screen.dart';
import '../features/story_player/presentation/chapter_player_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.quests,
    routes: [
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
        path: '/chapter/:id',
        builder: (context, state) => ChapterPlayerScreen(chapterId: state.pathParameters['id']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
