import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/events_repository.dart';
import '../../domain/event_model.dart';

class ExploreState {
  const ExploreState({
    this.events = const [],
    this.availableCities = const [],
    this.searchQuery = '',
    this.selectedCity,
    this.selectedCategory,
    this.selectedPricing,
    this.followingOnly = false,
    this.page = 1,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final List<EventModel> events;
  final List<String> availableCities;
  final String searchQuery;
  final String? selectedCity;
  final EventCategory? selectedCategory;
  final PricingType? selectedPricing;
  final bool followingOnly;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      selectedCity != null ||
      selectedCategory != null ||
      selectedPricing != null ||
      followingOnly;

  ExploreState copyWith({
    List<EventModel>? events,
    List<String>? availableCities,
    String? searchQuery,
    String? selectedCity,
    bool clearCity = false,
    EventCategory? selectedCategory,
    bool clearCategory = false,
    PricingType? selectedPricing,
    bool clearPricing = false,
    bool? followingOnly,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExploreState(
      events: events ?? this.events,
      availableCities: availableCities ?? this.availableCities,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCity: clearCity ? null : (selectedCity ?? this.selectedCity),
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      selectedPricing: clearPricing
          ? null
          : (selectedPricing ?? this.selectedPricing),
      followingOnly: followingOnly ?? this.followingOnly,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final exploreProvider = NotifierProvider<ExploreNotifier, ExploreState>(
  ExploreNotifier.new,
);

class ExploreNotifier extends Notifier<ExploreState> {
  static const int _pageSize = 8;

  @override
  ExploreState build() => const ExploreState();

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, page: 1, clearError: true);

    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .fetchEvents(
            q: state.searchQuery,
            city: state.selectedCity,
            category: state.selectedCategory,
            pricingType: state.selectedPricing,
            followingOnly: state.followingOnly,
            page: 1,
            limit: _pageSize,
          );

      state = state.copyWith(
        events: result.events,
        availableCities: result.availableCities,
        page: result.pagination.page,
        hasMore: result.pagination.hasMore,
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    final nextPage = state.page + 1;
    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .fetchEvents(
            q: state.searchQuery,
            city: state.selectedCity,
            category: state.selectedCategory,
            pricingType: state.selectedPricing,
            followingOnly: state.followingOnly,
            page: nextPage,
            limit: _pageSize,
          );

      state = state.copyWith(
        events: [...state.events, ...result.events],
        page: result.pagination.page,
        hasMore: result.pagination.hasMore,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoadingMore: false, errorMessage: e.message);
    }
  }

  Future<void> setSearchQuery(String query) async {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
    await loadInitial();
  }

  Future<void> setCity(String? city) async {
    state = state.copyWith(
      selectedCity: city,
      clearCity: city == null || city.isEmpty,
    );
    await loadInitial();
  }

  Future<void> setCategory(EventCategory? category) async {
    state = state.copyWith(
      selectedCategory: category,
      clearCategory: category == null,
    );
    await loadInitial();
  }

  Future<void> setPricing(PricingType? pricing) async {
    state = state.copyWith(
      selectedPricing: pricing,
      clearPricing: pricing == null,
    );
    await loadInitial();
  }

  Future<void> toggleFollowingOnly() async {
    state = state.copyWith(followingOnly: !state.followingOnly);
    await loadInitial();
  }

  Future<void> clearAllFilters() async {
    state = const ExploreState();
    await loadInitial();
  }
}
