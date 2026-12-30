import '../../tickets/domain/ticket_model.dart';

class CheckInResult {
  const CheckInResult({
    required this.paymentPending,
    required this.checkedIn,
    required this.ticket,
  });

  final bool paymentPending;
  final bool checkedIn;
  final TicketModel ticket;

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    return CheckInResult(
      paymentPending: (json['paymentPending'] as bool? ?? false),
      checkedIn: (json['checkedIn'] as bool? ?? false),
      ticket: TicketModel.fromJson(json['ticket'] as Map<String, dynamic>),
    );
  }
}

class AttendeeStats {
  const AttendeeStats({
    this.checkedInCount = 0,
    this.bookedSeats = 0,
    this.capacity = 0,
    this.validCount = 0,
    this.cancelledCount = 0,
    this.pendingPaymentCount = 0,
    this.totalCollected = 0,
    this.currency = 'PKR',
  });

  final int checkedInCount;
  final int bookedSeats;
  final int capacity;
  final int validCount;
  final int cancelledCount;
  final int pendingPaymentCount;
  final num totalCollected;
  final String currency;

  factory AttendeeStats.fromJson(Map<String, dynamic> json) {
    return AttendeeStats(
      checkedInCount: (json['checkedInCount'] as num? ?? 0).toInt(),
      bookedSeats: (json['bookedSeats'] as num? ?? 0).toInt(),
      capacity: (json['capacity'] as num? ?? 0).toInt(),
      validCount: (json['validCount'] as num? ?? 0).toInt(),
      cancelledCount: (json['cancelledCount'] as num? ?? 0).toInt(),
      pendingPaymentCount: (json['pendingPaymentCount'] as num? ?? 0).toInt(),
      totalCollected: (json['totalCollected'] as num? ?? 0),
      currency: (json['currency'] ?? 'PKR') as String,
    );
  }
}

class EventAttendeesResult {
  const EventAttendeesResult({
    required this.attendees,
    required this.stats,
  });

  final List<TicketModel> attendees;
  final AttendeeStats stats;

  factory EventAttendeesResult.fromJson(Map<String, dynamic> json) {
    final rawAttendees = json['attendees'] as List<dynamic>? ?? const [];
    final rawStats = json['stats'] as Map<String, dynamic>? ?? const {};
    return EventAttendeesResult(
      attendees: rawAttendees
          .map((item) => TicketModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      stats: AttendeeStats.fromJson(rawStats),
    );
  }
}
