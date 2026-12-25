import 'challenge_link.dart';
import '../features/organizer/organizer_screen.dart';
import '../features/expeditions/friend_challenge.dart';
import '../features/expeditions/vasily_room.dart';
import '../features/expeditions/discovery_detail.dart';
import '../features/expeditions/notebook.dart';
import 'package:material_ui/material_ui.dart';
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
      if (const bool.fromEnvironment('ANFILADA_PREVIEW') &&
          state.matchedLocation.startsWith('/battles/territory')) {
        return '/battles';
      }
      final atLogin = state.matchedLocation == '/login';
      if (atLogin && !needsSignIn()) {
        return state.uri.queryParameters['from'] == 'profile'
            ? '/profile'
            : '/rest';
      }
      return null;
    },
    routes: [
      _materialRoute(
          path: '/pixel-lab',
          builder: (context, state) => const PixelTrialScreen()),
      _materialRoute(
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
                pageBuilder: (context, state) =>
                    _fadePage(state, const LeaderboardScreen(), context)),
            GoRoute(
                path: '/recover',
                pageBuilder: (context, state) =>
                    _fadePage(state, const RecoveryScreen(), context)),
            GoRoute(path: '/journey', redirect: (context, state) => '/where'),
            _materialRoute(
                path: '/story/:location',
                builder: (context, state) {
                  final location = state.pathParameters['location'];
                  if (location != 'museum' && location != 'home') {
                    return const LocationChoiceScreen();
                  }
                  return StoryPlayerScreen(
                      location: StoryLocation.values.byName(location!));
                }),
            _materialRoute(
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
            _materialRoute(
                path: '/login',
                builder: (context, state) => AuthScreen(
                    create: state.uri.queryParameters['create'] == '1')),
            ShellRoute(builder: (context, state, child) => child, routes: [
              _materialRoute(
                  path: '/review/copy',
                  builder: (context, state) => const CopyScreen()),
              _materialRoute(
                  path: '/course/:slug/photos',
                  builder: (context, state) => PhotoQuestScreen(
                      courseSlug: state.pathParameters['slug']!)),
              _materialRoute(
                  path: '/studio',
                  builder: (context, state) => const StudioScreen()),
              _materialRoute(
                  path: '/studio/gallery',
                  builder: (context, state) => const StudioGalleryScreen()),
              _materialRoute(
                  path: '/missions',
                  builder: (context, state) => const MissionsScreen()),
              _materialRoute(
                  path: '/mission/:id',
                  builder: (context, state) =>
                      MissionScreen(id: state.pathParameters['id']!)),
              _materialRoute(
                  path: '/mission/:id/album',
                  builder: (context, state) => MissionScreen(
                      id: state.pathParameters['id']!, showAlbum: true)),
              _materialRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
              GoRoute(
                path: '/battles',
                pageBuilder: (context, state) =>
                    _fadePage(state, const BattlesScreen(), context),
              ),
              _materialRoute(
                path: '/course/:slug/quests',
                builder: (context, state) => QuestsScreen(
                  courseSlug: state.pathParameters['slug']!,
                  hallSlug: state.uri.queryParameters['hall'],
                ),
              ),
              _materialRoute(
                path: '/quest/:id',
                builder: (context, state) =>
                    QuestPlayScreen(questId: state.pathParameters['id']!),
              ),
              _materialRoute(
                path: '/battles/territory',
                builder: (context, state) => const TerritoryScreen(),
              ),
              _materialRoute(
                path: '/battles/territory/panorama',
                builder: (context, state) => const PanoramaScreen(),
              ),
              _materialRoute(
                path: '/battles/territory/practice',
                builder: (context, state) => const TerritoryPracticeScreen(),
              ),
              _materialRoute(
                path: '/battles/practice',
                builder: (context, state) => PracticeScreen(
                    format: BattleFormat.parse(
                        state.uri.queryParameters['format'])),
              ),
              _materialRoute(
                path: '/battles/new',
                builder: (context, state) => BattleSetupScreen(
                  format:
                      BattleFormat.parse(state.uri.queryParameters['format']),
                  mode: state.uri.queryParameters['mode'] == 'live'
                      ? BattleMode.live
                      : BattleMode.turnBased,
                ),
              ),
              _materialRoute(
                path: '/battle/:code',
                builder: (context, state) =>
                    BattleScreen(code: state.pathParameters['code']!),
              ),
              _materialRoute(
                path: '/map',
                builder: (context, state) => const MapScreen(),
              ),
              _materialRoute(
                path: '/review',
                builder: (context, state) => const ReviewScreen(),
              ),
              _materialRoute(
                path: '/shop',
                builder: (context, state) => const ShopScreen(),
              ),
              _materialRoute(
                path: '/hermitage',
                builder: (context, state) => const HermitageScreen(),
              ),
              _materialRoute(
                path: '/course/:slug',
                builder: (context, state) =>
                    CourseScreen(slug: state.pathParameters['slug']!),
              ),
              _materialRoute(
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

/// Where a screen's own back or close control leads, for a host back button such as
/// Telegram's. Keep in step with those controls. Pushed pages pop instead; null means
/// a top-level screen, where the host closes the app.
String? parentLocation(String path) => switch (Uri(path: path).pathSegments) {
      ['battle', _] || ['battles', _] => '/battles',
      ['battles', 'territory', _] => '/battles/territory',
      ['battles'] ||
      ['profile'] ||
      ['museum-plan'] ||
      ['adventures', _] =>
        '/rest',
      ['shop'] ||
      ['room'] ||
      ['notebook'] ||
      ['login'] ||
      ['leaderboard'] ||
      ['organizer'] =>
        '/profile',
      ['recover'] => '/login',
      ['organized', _] => '/organizer',
      ['notebook', _] => '/notebook',
      ['notebook', final id, 'practice'] => '/notebook/$id',
      ['story', final location] ||
      ['solutions', final location, _] =>
        '/adventures/$location',
      ['quick', _] => '/adventures/home',
      ['challenge', _] => '/where',
      ['missions'] || ['studio'] => '/home',
      ['mission', ...] => '/missions',
      ['studio', 'gallery'] => '/studio',
      _ => null,
    };

// go_router 14 recognises only the legacy SDK MaterialApp, so choose pages explicitly.
GoRoute _materialRoute({
  required String path,
  required GoRouterWidgetBuilder builder,
}) =>
    GoRoute(
      path: path,
      pageBuilder: (context, state) => MaterialPage<void>(
        key: state.pageKey,
        name: state.name ?? state.path,
        arguments: <String, String>{
          ...state.pathParameters,
          ...state.uri.queryParameters,
        },
        restorationId: state.pageKey.value,
        child: builder(context, state),
      ),
    );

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
