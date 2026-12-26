import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/event_detail_model.dart';
import '../domain/event_model.dart';

final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(ref.watch(dioClientProvider).dio);
});

class EventsRepository {
  EventsRepository(this._dio);

  final Dio _dio;

  Future<PaginatedEventsResult> fetchEvents({
    String? q,
    String? city,
    EventCategory? category,
    PricingType? pricingType,
    EventMode? mode,
    bool followingOnly = false,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final trimmedQuery = q?.trim();
      final trimmedCity = city?.trim();

      final queryParams = <String, dynamic>{
        'page': page,
        'limit': limit,
        if (trimmedQuery != null && trimmedQuery.isNotEmpty) 'q': trimmedQuery,
        if (trimmedCity != null && trimmedCity.isNotEmpty) 'city': trimmedCity,
        'category': ?category?.apiValue,
        'pricingType': ?pricingType?.apiValue,
        'mode': ?mode?.apiValue,
        if (followingOnly) 'followingOnly': 'true',
      };

      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.events,
        queryParameters: queryParams,
      );

      final data = response.data!['data'] as Map<String, dynamic>;
      return PaginatedEventsResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<EventDetailResult> fetchEventDetail(String eventId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.eventById(eventId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return EventDetailResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<OrganizerPublicProfile> fetchOrganizerProfile(
    String organizerId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.organizerById(organizerId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return OrganizerPublicProfile.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<FollowToggleResult> toggleFollowOrganizer(String organizerId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.followOrganizer(organizerId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return FollowToggleResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
