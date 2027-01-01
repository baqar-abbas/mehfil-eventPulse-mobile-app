class RouteNames {
  RouteNames._();

  static const String splash = 'splash';
  static const String onboarding = 'onboarding';
  static const String login = 'login';
  static const String signup = 'signup';

  static const String explore = 'explore';
  static const String eventDetail = 'eventDetail';
  static const String organizerProfile = 'organizerProfile';
  static const String myTickets = 'myTickets';
  static const String qrPass = 'qrPass';
  static const String organizerEvents = 'organizerEvents';
  static const String createEvent = 'createEvent';
  static const String editEvent = 'editEvent';
  static const String qrScanner = 'qrScanner';
  static const String eventAttendees = 'eventAttendees';
  static const String profile = 'profile';
}

class RoutePaths {
  RoutePaths._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';

  static const String explore = '/explore';
  static const String eventDetail = '/events/:id';
  static const String organizerProfile = '/organizers/:id';
  static const String myTickets = '/my-tickets';
  static const String qrPass = '/tickets/:id';
  static const String organizerEvents = '/organizer/events';
  static const String createEvent = '/organizer/create';
  static const String editEvent = '/organizer/events/:id/edit';
  static const String qrScanner = '/organizer/events/:id/scan';
  static const String eventAttendees = '/organizer/events/:id/attendees';
  static const String profile = '/profile';
}
