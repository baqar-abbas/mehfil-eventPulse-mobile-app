import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../events/domain/event_model.dart';
import '../../data/organizer_events_repository.dart';

enum OrganizerEventFilter {
  upcoming('upcoming', 'Upcoming'),
  past('past', 'Past'),
  all('all', 'All');

  const OrganizerEventFilter(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class OrganizerEventsState {
  const OrganizerEventsState({
    this.events = const [],
    this.stats = const OrganizerEventsStats(),
    this.filter = OrganizerEventFilter.upcoming,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final List<EventModel> events;
  final OrganizerEventsStats stats;
  final OrganizerEventFilter filter;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  OrganizerEventsState copyWith({
    List<EventModel>? events,
    OrganizerEventsStats? stats,
    OrganizerEventFilter? filter,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OrganizerEventsState(
      events: events ?? this.events,
      stats: stats ?? this.stats,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final organizerEventsProvider =
    NotifierProvider<OrganizerEventsNotifier, OrganizerEventsState>(
      OrganizerEventsNotifier.new,
    );

class OrganizerEventsNotifier extends Notifier<OrganizerEventsState> {
  @override
  OrganizerEventsState build() => const OrganizerEventsState();

  Future<void> loadEvents({OrganizerEventFilter? filter}) async {
    final activeFilter = filter ?? state.filter;
    state = state.copyWith(
      filter: activeFilter,
      isLoading: true,
      clearError: true,
    );

    try {
      final result = await ref
          .read(organizerEventsRepositoryProvider)
          .fetchMyEvents(filter: activeFilter.apiValue);

      state = state.copyWith(
        events: result.events,
        stats: result.stats,
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<bool> createEvent({
    required String title,
    required String description,
    required EventCategory category,
    required EventMode mode,
    required String city,
    required String venue,
    required String meetingLink,
    required DateTime startDate,
    required DateTime endDate,
    required int capacity,
    required PricingType pricingType,
    required num price,
    required String currency,
    File? bannerFile,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await ref
          .read(organizerEventsRepositoryProvider)
          .createEvent(
            title: title,
            description: description,
            category: category,
            mode: mode,
            city: city,
            venue: venue,
            meetingLink: meetingLink,
            startDate: startDate,
            endDate: endDate,
            capacity: capacity,
            pricingType: pricingType,
            price: price,
            currency: currency,
            bannerFile: bannerFile,
          );
      state = state.copyWith(isSubmitting: false);
      await loadEvents();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> updateEvent(
    String eventId, {
    required String title,
    required String description,
    required EventCategory category,
    required EventMode mode,
    required String city,
    required String venue,
    required String meetingLink,
    required DateTime startDate,
    required DateTime endDate,
    required int capacity,
    required PricingType pricingType,
    required num price,
    required String currency,
    File? bannerFile,
    bool removeBanner = false,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await ref
          .read(organizerEventsRepositoryProvider)
          .updateEvent(
            eventId,
            title: title,
            description: description,
            category: category,
            mode: mode,
            city: city,
            venue: venue,
            meetingLink: meetingLink,
            startDate: startDate,
            endDate: endDate,
            capacity: capacity,
            pricingType: pricingType,
            price: price,
            currency: currency,
            bannerFile: bannerFile,
            removeBanner: removeBanner,
          );
      state = state.copyWith(isSubmitting: false);
      await loadEvents();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> cancelEvent(String eventId) async {
    state = state.copyWith(clearError: true);
    try {
      await ref
          .read(organizerEventsRepositoryProvider)
          .updateEvent(eventId, status: EventStatus.cancelled);
      await loadEvents();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    state = state.copyWith(clearError: true);
    try {
      await ref.read(organizerEventsRepositoryProvider).deleteEvent(eventId);
      await loadEvents();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  EventModel? findById(String id) {
    for (final event in state.events) {
      if (event.id == id) return event;
    }
    return null;
  }
}
