import 'challenge_link.dart';
import '../features/organizer/organizer_screen.dart';
import '../features/expeditions/friend_challenge.dart';
import '../features/expeditions/vasily_room.dart';
import '../features/expeditions/discovery_detail.dart';
import '../features/expeditions/notebook.dart';
import 'package:flutter/material.dart';
import '../features/auth/recovery_screen.dart';
import '../features/leaderboard/leaderboard_screen.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screen.dart';
import '../features/battles/battle_screen.dart';
import '../features/battles/battle_setup_screen.dart';
import '../features/battles/battles_screen.dart';
import '../features/battles/practice_screen.dart';
import '../features/battles/territory/territory_screen.dart';
import '../features/battles/territory/panorama/panorama_screen.dart';
import '../features/home/home_screen.dart';
import '../features/story/presentation/story_screens.dart';
import '../features/story/presentation/story_entry.dart';
import '../features/story/presentation/adventure_selection.dart';
import '../features/story/presentation/level_solution.dart';
import '../features/story/domain/story.dart';
import '../features/pixel_trial/pixel_trial_screen.dart';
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
import '../design/pixel_navigation.dart';
import '../features/expeditions/planner_screen.dart';

/// All routes live here. Slice 1 owns this file; other slices request additions.
///
/// Guest play is available immediately. Authentication is an optional profile action.
GoRouter buildRouter({
  required bool Function() needsSignIn,
  Listenable? authChanges,
  String? initialLocation,
}) {
  return GoRouter(
    initialLocation: initialLocation ??
        initialAppLocation(Uri.base,
            pixelTrial: const bool.fromEnvironment('PIXEL_TRIAL')),
    overridePlatformDefaultLocation: true,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final atLogin = state.matchedLocation == '/login';
      return atLogin && !needsSignIn() ? '/rest' : null;
    },
    routes: [
      GoRoute(
          path: '/pixel-lab',
          builder: (context, state) => const PixelTrialScreen()),
      GoRoute(
          path: '/where',
          builder: (context, state) => const LocationChoiceScreen()),
      ShellRoute(
          builder: (context, state, child) => Scaffold(
                body: child,
                bottomNavigationBar: const PixelNavigation(),
              ),
          routes: [
            GoRoute(
                path: '/organizer',
                builder: (context, state) => const OrganizerScreen()),
            GoRoute(
                path: '/organized/:code',
                builder: (context, state) =>
                    OrganizedPlayer(code: state.pathParameters['code']!)),
            GoRoute(
                path: '/museum-plan',
                pageBuilder: (context, state) =>
                    _fadePage(state, const ExpeditionPlannerScreen(), context)),
            GoRoute(
                path: '/adventures/:location',
                pageBuilder: (context, state) {
                  final name = state.pathParameters['location'];
                  final location = name == 'museum'
                      ? StoryLocation.museum
                      : StoryLocation.home;
                  return CustomTransitionPage<void>(
                      key: state.pageKey,
                      transitionDuration:
                          MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 350),
                      child: AdventureSelectionScreen(location: location),
                      transitionsBuilder:
                          (context, animation, secondary, child) =>
                              FadeTransition(opacity: animation, child: child));
                }),
            GoRoute(
                path: '/quick/:code',
                pageBuilder: (context, state) => _fadePage(
                    state,
                    FriendChallengeScreen(
                        code: state.pathParameters['code']!, quick: true),
                    context)),
            GoRoute(
                path: '/challenge/:code',
                pageBuilder: (context, state) => _fadePage(
                    state,
                    FriendChallengeScreen(code: state.pathParameters['code']!),
                    context)),
            GoRoute(
                path: '/rest',
                pageBuilder: (context, state) =>
                    _fadePage(state, const PlayLocationScreen(), context)),
            GoRoute(
                path: '/leaderboard',
                builder: (context, state) => const LeaderboardScreen()),
            GoRoute(
                path: '/recover',
                builder: (context, state) => const RecoveryScreen()),
            GoRoute(path: '/journey', redirect: (context, state) => '/where'),
            GoRoute(
                path: '/story/:location',
                builder: (context, state) {
                  final location = state.pathParameters['location'];
                  if (location != 'museum' && location != 'home') {
                    return const LocationChoiceScreen();
                  }
                  return StoryPlayerScreen(
                      location: StoryLocation.values.byName(location!));
                }),
            GoRoute(
                path: '/solutions/:location/:level',
                builder: (context, state) => LevelSolutionScreen(
                    location: state.pathParameters['location'] == 'museum'
                        ? StoryLocation.museum
                        : StoryLocation.home,
                    number: int.tryParse(state.pathParameters['level'] ?? '') ??
                        0)),
            GoRoute(
                path: '/room',
                pageBuilder: (context, state) =>
                    _fadePage(state, const VasilyRoomScreen(), context)),
            GoRoute(
                path: '/profile',
                pageBuilder: (context, state) =>
                    _fadePage(state, const ProfileScreen(), context)),
            GoRoute(
                path: '/notebook/:id/practice',
                pageBuilder: (context, state) => _fadePage(
                    state,
                    DiscoveryPracticeScreen(id: state.pathParameters['id']!),
                    context)),
            GoRoute(
                path: '/notebook/:id',
                pageBuilder: (context, state) => _fadePage(
                    state,
                    DiscoveryDetailScreen(id: state.pathParameters['id']!),
                    context)),
            GoRoute(
                path: '/notebook',
                pageBuilder: (context, state) =>
                    _fadePage(state, const DiscoveryNotebookScreen(), context)),
            GoRoute(
                path: '/login',
                builder: (context, state) => const AuthScreen()),
            ShellRoute(builder: (context, state, child) => child, routes: [
              GoRoute(
                  path: '/review/copy',
                  builder: (context, state) => const CopyScreen()),
              GoRoute(
                  path: '/course/:slug/photos',
                  builder: (context, state) => PhotoQuestScreen(
                      courseSlug: state.pathParameters['slug']!)),
              GoRoute(
                  path: '/studio',
                  builder: (context, state) => const StudioScreen()),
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
                  builder: (context, state) => MissionScreen(
                      id: state.pathParameters['id']!, showAlbum: true)),
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
              GoRoute(
                path: '/battles',
                builder: (context, state) => const BattlesScreen(),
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
            ]),
          ]),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('No route for ${state.uri}')),
    ),
  );
}

CustomTransitionPage<void> _fadePage(
        GoRouterState state, Widget child, BuildContext context) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      child: child,
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    );
