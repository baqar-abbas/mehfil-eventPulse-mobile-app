enum EventCategory {
  tech('tech', 'Tech'),
  university('university', 'University'),
  sports('sports', 'Sports'),
  workshop('workshop', 'Workshop'),
  cultural('cultural', 'Cultural'),
  community('community', 'Community'),
  other('other', 'Other');

  const EventCategory(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EventCategory fromString(String? value) {
    return EventCategory.values.firstWhere(
      (c) => c.apiValue == value,
      orElse: () => EventCategory.other,
    );
  }
}

enum EventMode {
  inPerson('in_person', 'In-Person'),
  online('online', 'Online');

  const EventMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EventMode fromString(String? value) {
    return EventMode.values.firstWhere(
      (m) => m.apiValue == value,
      orElse: () => EventMode.inPerson,
    );
  }
}

enum PricingType {
  free('free', 'Free'),
  payAtVenue('pay_at_venue', 'Pay at Venue');

  const PricingType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PricingType fromString(String? value) {
    return PricingType.values.firstWhere(
      (p) => p.apiValue == value,
      orElse: () => PricingType.free,
    );
  }
}

enum EventStatus {
  published('published', 'Published'),
  cancelled('cancelled', 'Cancelled');

  const EventStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EventStatus fromString(String? value) {
    return EventStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => EventStatus.published,
    );
  }
}

class EventOrganizerSummary {
  const EventOrganizerSummary({
    required this.id,
    this.name = '',
    this.organizationName = '',
    this.city = '',
  });

  final String id;
  final String name;
  final String organizationName;
  final String city;

  String get displayName =>
      organizationName.isNotEmpty ? organizationName : name;

  factory EventOrganizerSummary.fromJson(Map<String, dynamic> json) {
    return EventOrganizerSummary(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      organizationName: (json['organizationName'] ?? '') as String,
      city: (json['city'] ?? '') as String,
    );
  }
}

class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.mode,
    required this.city,
    required this.venue,
    required this.meetingLink,
    required this.startDate,
    required this.endDate,
    required this.capacity,
    required this.bookedSeats,
    required this.pricingType,
    required this.price,
    required this.currency,
    required this.bannerUrl,
    required this.status,
    required this.organizer,
  });

  final String id;
  final String title;
  final String description;
  final EventCategory category;
  final EventMode mode;
  final String city;
  final String venue;
  final String meetingLink;
  final DateTime startDate;
  final DateTime endDate;
  final int capacity;
  final int bookedSeats;
  final PricingType pricingType;
  final num price;
  final String currency;
  final String bannerUrl;
  final EventStatus status;
  final EventOrganizerSummary organizer;

  int get remainingSeats =>
      (capacity - bookedSeats) > 0 ? (capacity - bookedSeats) : 0;

  bool get isPast => endDate.isBefore(DateTime.now());
  bool get isCancelled => status == EventStatus.cancelled;
  bool get isFree => pricingType == PricingType.free;

  String get priceLabel =>
      isFree ? 'Free' : 'Pay at Venue • $currency ${_formatPrice(price)}';

  String get locationLabel =>
      mode == EventMode.online ? 'Online Event' : '$venue, $city';

  static String _formatPrice(num value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final orgRaw = json['organizer'];
    final organizer = orgRaw is Map<String, dynamic>
        ? EventOrganizerSummary.fromJson(orgRaw)
        : EventOrganizerSummary(id: (orgRaw ?? '') as String);

    return EventModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      category: EventCategory.fromString(json['category'] as String?),
      mode: EventMode.fromString(json['mode'] as String?),
      city: (json['city'] ?? '') as String,
      venue: (json['venue'] ?? '') as String,
      meetingLink: (json['meetingLink'] ?? '') as String,
      startDate: DateTime.parse(json['startDate'] as String).toLocal(),
      endDate: DateTime.parse(json['endDate'] as String).toLocal(),
      capacity: (json['capacity'] as num).toInt(),
      bookedSeats: (json['bookedSeats'] as num? ?? 0).toInt(),
      pricingType: PricingType.fromString(json['pricingType'] as String?),
      price: (json['price'] as num? ?? 0),
      currency: (json['currency'] ?? 'PKR') as String,
      bannerUrl: (json['bannerUrl'] ?? '') as String,
      status: EventStatus.fromString(json['status'] as String?),
      organizer: organizer,
    );
  }
}

class OrganizerEventsStats {
  const OrganizerEventsStats({
    this.totalEvents = 0,
    this.upcomingCount = 0,
    this.pastCount = 0,
    this.totalBookedSeats = 0,
    this.totalCapacity = 0,
  });

  final int totalEvents;
  final int upcomingCount;
  final int pastCount;
  final int totalBookedSeats;
  final int totalCapacity;

  factory OrganizerEventsStats.fromJson(Map<String, dynamic> json) {
    return OrganizerEventsStats(
      totalEvents: (json['totalEvents'] as num? ?? 0).toInt(),
      upcomingCount: (json['upcomingCount'] as num? ?? 0).toInt(),
      pastCount: (json['pastCount'] as num? ?? 0).toInt(),
      totalBookedSeats: (json['totalBookedSeats'] as num? ?? 0).toInt(),
      totalCapacity: (json['totalCapacity'] as num? ?? 0).toInt(),
    );
  }
}

class OrganizerEventsResult {
  const OrganizerEventsResult({required this.events, required this.stats});

  final List<EventModel> events;
  final OrganizerEventsStats stats;
}
