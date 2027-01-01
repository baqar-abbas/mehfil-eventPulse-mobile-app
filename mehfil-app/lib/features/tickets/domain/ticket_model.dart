import '../../events/domain/event_model.dart';

enum TicketStatus {
  valid('valid', 'Valid'),
  checkedIn('checked_in', 'Checked In'),
  cancelled('cancelled', 'Cancelled');

  const TicketStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TicketStatus fromString(String? value) {
    return TicketStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => TicketStatus.valid,
    );
  }
}

enum PaymentStatus {
  notRequired('not_required', 'Free Entry'),
  pending('pending', 'Pay at Venue'),
  paid('paid', 'Paid'),
  refunded('refunded', 'Refunded');

  const PaymentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PaymentStatus fromString(String? value) {
    return PaymentStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => PaymentStatus.notRequired,
    );
  }
}

class TicketEventSummary {
  const TicketEventSummary({
    required this.id,
    required this.title,
    required this.category,
    required this.mode,
    required this.city,
    required this.venue,
    required this.meetingLink,
    required this.startDate,
    required this.endDate,
    required this.bannerUrl,
    required this.status,
    required this.organizerName,
  });

  final String id;
  final String title;
  final EventCategory category;
  final EventMode mode;
  final String city;
  final String venue;
  final String meetingLink;
  final DateTime startDate;
  final DateTime endDate;
  final String bannerUrl;
  final EventStatus status;
  final String organizerName;

  bool get isPast => endDate.isBefore(DateTime.now());
  String get locationLabel =>
      mode == EventMode.online ? 'Online Event' : '$venue, $city';

  factory TicketEventSummary.fromJson(Map<String, dynamic> json) {
    final org = json['organizer'];
    String organizerName = 'Organizer';
    if (org is Map<String, dynamic>) {
      final orgName = (org['organizationName'] ?? '') as String;
      final name = (org['name'] ?? '') as String;
      organizerName = orgName.isNotEmpty
          ? orgName
          : (name.isNotEmpty ? name : 'Organizer');
    } else if (json['organizerName'] is String) {
      organizerName = json['organizerName'] as String;
    }

    return TicketEventSummary(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      category: EventCategory.fromString(json['category'] as String?),
      mode: EventMode.fromString(json['mode'] as String?),
      city: (json['city'] ?? '') as String,
      venue: (json['venue'] ?? '') as String,
      meetingLink: (json['meetingLink'] ?? '') as String,
      startDate: DateTime.parse(json['startDate'] as String).toLocal(),
      endDate: DateTime.parse(json['endDate'] as String).toLocal(),
      bannerUrl: (json['bannerUrl'] ?? '') as String,
      status: EventStatus.fromString(json['status'] as String?),
      organizerName: organizerName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.apiValue,
      'mode': mode.apiValue,
      'city': city,
      'venue': venue,
      'meetingLink': meetingLink,
      'startDate': startDate.toUtc().toIso8601String(),
      'endDate': endDate.toUtc().toIso8601String(),
      'bannerUrl': bannerUrl,
      'status': status.apiValue,
      'organizerName': organizerName,
    };
  }
}

class TicketModel {
  const TicketModel({
    required this.id,
    required this.ticketCode,
    required this.qrToken,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.amountDue,
    required this.amountPaid,
    required this.currency,
    required this.event,
    required this.attendeeName,
    required this.attendeeEmail,
    this.attendeeCity = '',
    required this.createdAt,
    this.checkedInAt,
    this.cancelledAt,
  });

  final String id;
  final String ticketCode;
  final String qrToken;
  final TicketStatus status;
  final PricingType paymentMethod;
  final PaymentStatus paymentStatus;
  final num amountDue;
  final num amountPaid;
  final String currency;
  final TicketEventSummary event;
  final String attendeeName;
  final String attendeeEmail;
  final String attendeeCity;
  final DateTime createdAt;
  final DateTime? checkedInAt;
  final DateTime? cancelledAt;

  bool get isValid => status == TicketStatus.valid;
  bool get isCheckedIn => status == TicketStatus.checkedIn;
  bool get isCancelled => status == TicketStatus.cancelled;
  bool get isPastOrInactive => isCancelled || event.isPast;

  String get paymentDisplayLabel {
    if (paymentMethod == PricingType.free) return 'Free RSVP';
    final amountText = amountDue == amountDue.roundToDouble()
        ? amountDue.toInt().toString()
        : amountDue.toStringAsFixed(2);
    return '$currency $amountText • ${paymentStatus.label}';
  }

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final attendee = json['attendee'] as Map<String, dynamic>? ?? const {};
    return TicketModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      ticketCode: (json['ticketCode'] ?? '') as String,
      qrToken: (json['qrToken'] ?? '') as String,
      status: TicketStatus.fromString(json['status'] as String?),
      paymentMethod: PricingType.fromString(json['paymentMethod'] as String?),
      paymentStatus: PaymentStatus.fromString(json['paymentStatus'] as String?),
      amountDue: (json['amountDue'] as num? ?? 0),
      amountPaid: (json['amountPaid'] as num? ?? 0),
      currency: (json['currency'] ?? 'PKR') as String,
      event: TicketEventSummary.fromJson(json['event'] as Map<String, dynamic>),
      attendeeName: (attendee['name'] ?? json['attendeeName'] ?? '') as String,
      attendeeEmail:
          (attendee['email'] ?? json['attendeeEmail'] ?? '') as String,
      attendeeCity:
          (attendee['city'] ?? json['attendeeCity'] ?? '') as String,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      checkedInAt: json['checkedInAt'] != null
          ? DateTime.parse(json['checkedInAt'] as String).toLocal()
          : null,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.parse(json['cancelledAt'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticketCode': ticketCode,
      'qrToken': qrToken,
      'status': status.apiValue,
      'paymentMethod': paymentMethod.apiValue,
      'paymentStatus': paymentStatus.apiValue,
      'amountDue': amountDue,
      'amountPaid': amountPaid,
      'currency': currency,
      'event': event.toJson(),
      'attendee': {
        'name': attendeeName,
        'email': attendeeEmail,
        'city': attendeeCity,
      },
      'createdAt': createdAt.toUtc().toIso8601String(),
      'checkedInAt': ?checkedInAt?.toUtc().toIso8601String(),
      'cancelledAt': ?cancelledAt?.toUtc().toIso8601String(),
    };
  }
}
