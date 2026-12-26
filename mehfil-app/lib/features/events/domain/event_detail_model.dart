import 'event_model.dart';

class PaginationMeta {
  const PaginationMeta({
    this.page = 1,
    this.limit = 10,
    this.total = 0,
    this.totalPages = 0,
    this.hasMore = false,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasMore;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: (json['page'] as num? ?? 1).toInt(),
      limit: (json['limit'] as num? ?? 10).toInt(),
      total: (json['total'] as num? ?? 0).toInt(),
      totalPages: (json['totalPages'] as num? ?? 0).toInt(),
      hasMore: (json['hasMore'] as bool? ?? false),
    );
  }
}

class PaginatedEventsResult {
  const PaginatedEventsResult({
    required this.events,
    required this.pagination,
    required this.availableCities,
  });

  final List<EventModel> events;
  final PaginationMeta pagination;
  final List<String> availableCities;

  factory PaginatedEventsResult.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['events'] as List<dynamic>? ?? const [];
    final rawPagination =
        json['pagination'] as Map<String, dynamic>? ?? const {};
    final rawCities = json['availableCities'] as List<dynamic>? ?? const [];

    return PaginatedEventsResult(
      events: rawEvents
          .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      pagination: PaginationMeta.fromJson(rawPagination),
      availableCities: rawCities.map((c) => c.toString()).toList(),
    );
  }
}

class EventDetailResult {
  const EventDetailResult({
    required this.event,
    required this.isFollowed,
    required this.followerCount,
    required this.hasBooked,
  });

  final EventModel event;
  final bool isFollowed;
  final int followerCount;
  final bool hasBooked;

  EventDetailResult copyWith({
    EventModel? event,
    bool? isFollowed,
    int? followerCount,
    bool? hasBooked,
  }) {
    return EventDetailResult(
      event: event ?? this.event,
      isFollowed: isFollowed ?? this.isFollowed,
      followerCount: followerCount ?? this.followerCount,
      hasBooked: hasBooked ?? this.hasBooked,
    );
  }

  factory EventDetailResult.fromJson(Map<String, dynamic> json) {
    return EventDetailResult(
      event: EventModel.fromJson(json['event'] as Map<String, dynamic>),
      isFollowed: (json['isFollowed'] as bool? ?? false),
      followerCount: (json['followerCount'] as num? ?? 0).toInt(),
      hasBooked: (json['hasBooked'] as bool? ?? false),
    );
  }
}

class OrganizerPublicProfile {
  const OrganizerPublicProfile({
    required this.organizer,
    required this.followerCount,
    required this.isFollowed,
    required this.upcomingEvents,
  });

  final EventOrganizerSummary organizer;
  final int followerCount;
  final bool isFollowed;
  final List<EventModel> upcomingEvents;

  OrganizerPublicProfile copyWith({bool? isFollowed, int? followerCount}) {
    return OrganizerPublicProfile(
      organizer: organizer,
      followerCount: followerCount ?? this.followerCount,
      isFollowed: isFollowed ?? this.isFollowed,
      upcomingEvents: upcomingEvents,
    );
  }

  factory OrganizerPublicProfile.fromJson(Map<String, dynamic> json) {
    final rawEvents = json['upcomingEvents'] as List<dynamic>? ?? const [];
    return OrganizerPublicProfile(
      organizer: EventOrganizerSummary.fromJson(
        json['organizer'] as Map<String, dynamic>,
      ),
      followerCount: (json['followerCount'] as num? ?? 0).toInt(),
      isFollowed: (json['isFollowed'] as bool? ?? false),
      upcomingEvents: rawEvents
          .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class FollowToggleResult {
  const FollowToggleResult({
    required this.isFollowed,
    required this.followerCount,
  });

  final bool isFollowed;
  final int followerCount;

  factory FollowToggleResult.fromJson(Map<String, dynamic> json) {
    return FollowToggleResult(
      isFollowed: (json['isFollowed'] as bool? ?? false),
      followerCount: (json['followerCount'] as num? ?? 0).toInt(),
    );
  }
}
