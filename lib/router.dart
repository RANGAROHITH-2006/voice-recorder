import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/my_folders_screen.dart';
import 'screens/music_folders_screen.dart';
import 'screens/recording_details_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/trash_screen.dart';
import 'models/recording.dart';

// Custom page transition builder for slide animation
CustomTransitionPage<void> buildSlideTransition({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Slide from left to right when opening
      const begin = Offset(1.0, 0.0);
      const end = Offset.zero;
      const curve = Curves.easeInOut;

      var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

      var offsetAnimation = animation.drive(tween);

      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    // Splash Screen (initial)
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),

    // Login Screen
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

    // Home Screen
    GoRoute(
      path: '/home',
      pageBuilder: (context, state) => buildSlideTransition(
        context: context,
        state: state,
        child: const HomeScreen(),
      ),
    ),

    // My Folders Screen
    GoRoute(
      path: '/my-folders',
      pageBuilder: (context, state) => buildSlideTransition(
        context: context,
        state: state,
        child: const MyFoldersScreen(),
      ),
    ),

    // Folders Screen (shows recordings in a folder)
    GoRoute(
      path: '/folders/:folderId',
      pageBuilder: (context, state) {
        final folderId = state.pathParameters['folderId']!;
        final folderName = state.uri.queryParameters['name'] ?? 'Folder';

        return buildSlideTransition(
          context: context,
          state: state,
          child: MusicFolderScreen(folderId: folderId, folderName: folderName),
        );
      },
    ),

    // Recording Details Screen
    GoRoute(
      path: '/recording-details',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final recording = extra?['recording'] as Recording?;

        if (recording == null) {
          return const Scaffold(
            body: Center(child: Text('Recording not provided')),
          );
        }

        return RecordingDetailsScreen(
          recording: recording,
        );
      },
    ),

    // Profile Screen
    GoRoute(
      path: '/profile',
      pageBuilder: (context, state) => buildSlideTransition(
        context: context,
        state: state,
        child: const ProfileScreen(),
      ),
    ),

    // Trash Screen
    GoRoute(
      path: '/trash',
      pageBuilder: (context, state) => buildSlideTransition(
        context: context,
        state: state,
        child: const TrashScreen(),
      ),
    ),
  ],
);
