import 'package:go_router/go_router.dart';
import 'package:turfio/features/home/presentation/home_screen.dart';
import 'package:turfio/my_bookings_screen.dart';
import 'package:turfio/profile_screen.dart';
import 'package:turfio/main_scaffold.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/home/presentation/turf_detail_screen.dart';

final goRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainScaffold(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: 'turf',
                  builder: (context, state) {
                    final turf = state.extra as TurfModel;
                    return TurfDetailScreen(turf: turf);
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/bookings',
              builder: (context, state) => const MyBookingsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
