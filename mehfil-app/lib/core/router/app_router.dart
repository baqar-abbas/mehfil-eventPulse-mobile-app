import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/events/domain/event_model.dart';
import '../../features/events/presentation/event_detail_screen.dart';
import '../../features/events/presentation/organizer_profile_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/organizer/presentation/create_event_screen.dart';
import '../../features/organizer/presentation/event_attendees_screen.dart';
import '../../features/organizer/presentation/organizer_events_screen.dart';
import '../../features/organizer/presentation/qr_scanner_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/tickets/domain/ticket_model.dart';
import '../../features/tickets/presentation/my_tickets_screen.dart';
import '../../features/tickets/presentation/qr_pass_screen.dart';
import 'role_scaffold_shell.dart';
import 'route_names.dart';

class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: true,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;

      if (authState.status == AuthStatus.initial) {
        return location == RoutePaths.splash ? null : RoutePaths.splash;
      }

      if (authState.status == AuthStatus.unauthenticated) {
        if (!authState.hasSeenOnboarding) {
          return location == RoutePaths.onboarding
              ? null
              : RoutePaths.onboarding;
        }

        final isAuthRoute =
            location == RoutePaths.login || location == RoutePaths.signup;
        return isAuthRoute ? null : RoutePaths.login;
      }

      final isOrganizer = authState.user?.isOrganizer ?? false;
      final defaultHome = isOrganizer
          ? RoutePaths.organizerEvents
          : RoutePaths.explore;

      final isPublicOnlyRoute =
          location == RoutePaths.splash ||
          location == RoutePaths.onboarding ||
          location == RoutePaths.login ||
          location == RoutePaths.signup;

      if (isPublicOnlyRoute) {
        return defaultHome;
      }

      if (!isOrganizer && location.startsWith('/organizer/')) {
        return RoutePaths.explore;
      }

      if (isOrganizer &&
          (location == RoutePaths.myTickets ||
              location.startsWith('/tickets/'))) {
        return RoutePaths.organizerEvents;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.signup,
        name: RouteNames.signup,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: RoutePaths.editEvent,
        name: RouteNames.editEvent,
        builder: (context, state) {
          final event = state.extra is EventModel
              ? state.extra as EventModel
              : null;
          return CreateEventScreen(
            initialEvent: event,
            eventId: state.pathParameters['id'],
          );
        },
      ),
      GoRoute(
        path: RoutePaths.eventDetail,
        name: RouteNames.eventDetail,
        builder: (context, state) => EventDetailScreen(
          eventId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.organizerProfile,
        name: RouteNames.organizerProfile,
        builder: (context, state) => OrganizerProfileScreen(
          organizerId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RoutePaths.qrPass,
        name: RouteNames.qrPass,
        builder: (context, state) {
          final ticket = state.extra is TicketModel
              ? state.extra as TicketModel
              : null;
          return QrPassScreen(
            ticketId: state.pathParameters['id']!,
            initialTicket: ticket,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.qrScanner,
        name: RouteNames.qrScanner,
        builder: (context, state) => QrScannerScreen(
          eventId: state.pathParameters['id']!,
          eventTitle: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: RoutePaths.eventAttendees,
        name: RouteNames.eventAttendees,
        builder: (context, state) => EventAttendeesScreen(
          eventId: state.pathParameters['id']!,
          eventTitle: state.extra is String ? state.extra as String : null,
        ),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return RoleScaffoldShell(
            location: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: RoutePaths.explore,
            name: RouteNames.explore,
            builder: (context, state) => const ExploreScreen(),
          ),
          GoRoute(
            path: RoutePaths.myTickets,
            name: RouteNames.myTickets,
            builder: (context, state) => const MyTicketsScreen(),
          ),
          GoRoute(
            path: RoutePaths.organizerEvents,
            name: RouteNames.organizerEvents,
            builder: (context, state) => const OrganizerEventsScreen(),
          ),
          GoRoute(
            path: RoutePaths.createEvent,
            name: RouteNames.createEvent,
            builder: (context, state) => const CreateEventScreen(),
          ),
          GoRoute(
            path: RoutePaths.profile,
            name: RouteNames.profile,
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Route not found: ${state.uri}',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
});
