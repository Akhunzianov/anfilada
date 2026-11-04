import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screen.dart';
import '../features/battles/battle_screen.dart';
import '../features/battles/battle_setup_screen.dart';
import '../features/battles/battles_screen.dart';
import '../features/battles/practice_screen.dart';
import '../features/battles/territory/territory_screen.dart';
import '../features/battles/territory/panorama/panorama_screen.dart';
import '../features/home/home_screen.dart';
import '../features/journey/presentation/journey_screen.dart';
import '../features/missions/mission_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/quests/quest_play_screen.dart';
import '../features/quests/quests_screen.dart';
import '../features/quests/photo_screen.dart';
import '../features/review/review_screen.dart';
import '../features/review/copy_screen.dart';
import '../features/shop/shop_screen.dart';
import '../features/studio/presentation/studio_screen.dart';
import '../features/studio/presentation/studio_gallery.dart';
import '../features/visit/course_intro_screen.dart';
import '../features/visit/course_screen.dart';
import '../features/visit/hermitage_screen.dart';
import '../features/visit/map_screen.dart';
import 'models.dart';
import 'shell.dart';

/// All routes live here. Slice 1 owns this file; other slices request additions.
///
/// [needsSignIn] is asked on every navigation and whenever [authChanges] fires: a
/// signed-out user on a server build is sent to /login, and to the path after signing in.
GoRouter buildRouter({
  required bool Function() needsSignIn,
  Listenable? authChanges,
  String initialLocation = '/journey',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final atLogin = state.matchedLocation == '/login';
      if (needsSignIn()) return atLogin ? null : '/login';
      return atLogin ? '/journey' : null;
    },
    routes: [
      GoRoute(
          path: '/review/copy',
          builder: (context, state) => const CopyScreen()),
      GoRoute(
          path: '/course/:slug/photos',
          builder: (context, state) =>
              PhotoQuestScreen(courseSlug: state.pathParameters['slug']!)),
      GoRoute(
          path: '/studio', builder: (context, state) => const StudioScreen()),
      GoRoute(
          path: '/studio/gallery',
          builder: (context, state) => const StudioGalleryScreen()),
      GoRoute(
          path: '/missions',
          builder: (context, state) => const MissionsScreen()),
      GoRoute(
          path: '/mission/:id',
          builder: (context, state) =>
              MissionScreen(id: state.pathParameters['id']!)),
      GoRoute(
          path: '/mission/:id/album',
          builder: (context, state) =>
              MissionScreen(id: state.pathParameters['id']!, showAlbum: true)),
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/journey',
            builder: (context, state) => const JourneyScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/battles',
            builder: (context, state) => const BattlesScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/course/:slug/quests',
        builder: (context, state) => QuestsScreen(
          courseSlug: state.pathParameters['slug']!,
          hallSlug: state.uri.queryParameters['hall'],
        ),
      ),
      GoRoute(
        path: '/quest/:id',
        builder: (context, state) =>
            QuestPlayScreen(questId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/battles/territory',
        builder: (context, state) => const TerritoryScreen(),
      ),
      GoRoute(
        path: '/battles/territory/panorama',
        builder: (context, state) => const PanoramaScreen(),
      ),
      GoRoute(
        path: '/battles/territory/practice',
        builder: (context, state) => const TerritoryPracticeScreen(),
      ),
      GoRoute(
        path: '/battles/practice',
        builder: (context, state) => const PracticeScreen(),
      ),
      GoRoute(
        path: '/battles/new',
        builder: (context, state) => BattleSetupScreen(
          mode: state.uri.queryParameters['mode'] == 'live'
              ? BattleMode.live
              : BattleMode.turnBased,
        ),
      ),
      GoRoute(
        path: '/battle/:code',
        builder: (context, state) =>
            BattleScreen(code: state.pathParameters['code']!),
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) => const MapScreen(),
      ),
      GoRoute(
        path: '/review',
        builder: (context, state) => const ReviewScreen(),
      ),
      GoRoute(
        path: '/shop',
        builder: (context, state) => const ShopScreen(),
      ),
      GoRoute(
        path: '/hermitage',
        builder: (context, state) => const HermitageScreen(),
      ),
      GoRoute(
        path: '/course/:slug',
        builder: (context, state) =>
            CourseScreen(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: '/course/:slug/intro',
        builder: (context, state) =>
            CourseIntroScreen(slug: state.pathParameters['slug']!),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('No route for ${state.uri}')),
    ),
  );
}
