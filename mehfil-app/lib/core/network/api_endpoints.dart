class ApiEndpoints {
  ApiEndpoints._();

  static const String health = '/health';
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  static const String events = '/events';
  static String eventById(String id) => '/events/$id';
  static String bookEvent(String id) => '/events/$id/book';
  static String checkInEvent(String id) => '/events/$id/check-in';
  static String eventAttendees(String id) => '/events/$id/attendees';
  static const String organizerEvents = '/organizer/events';
  static String organizerById(String id) => '/organizer/$id';
  static String followOrganizer(String id) => '/organizer/$id/follow';

  static const String myTickets = '/tickets/my';
  static String ticketById(String id) => '/tickets/$id';
  static String cancelTicket(String id) => '/tickets/$id/cancel';
}
