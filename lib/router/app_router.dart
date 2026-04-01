import 'package:go_router/go_router.dart';
import 'package:turfio/features/home/presentation/home_screen.dart';
import 'package:turfio/my_bookings_screen.dart';
import 'package:turfio/player_profile.dart';
import 'package:turfio/main_scaffold.dart';
import 'package:turfio/features/home/domain/turf_model.dart';
import 'package:turfio/features/home/presentation/turf_detail_screen.dart';
import 'package:turfio/features/bookings/domain/booking_model.dart';
import 'package:turfio/booking_details_screen.dart';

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
              routes: [
                GoRoute(
                  path: 'booking_details',
                  builder: (context, state) {
                    final booking = state.extra as BookingModel;
                    return BookingDetailsScreen(booking: booking);
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const PlayerProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
