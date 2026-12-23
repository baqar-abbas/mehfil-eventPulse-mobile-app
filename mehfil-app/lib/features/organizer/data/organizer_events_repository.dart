import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../events/domain/event_model.dart';

final organizerEventsRepositoryProvider = Provider<OrganizerEventsRepository>((
  ref,
) {
  return OrganizerEventsRepository(ref.watch(dioClientProvider).dio);
});

class OrganizerEventsRepository {
  OrganizerEventsRepository(this._dio);

  final Dio _dio;

  Future<OrganizerEventsResult> fetchMyEvents({String filter = 'all'}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.organizerEvents,
        queryParameters: {'filter': filter},
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      final rawEvents = data['events'] as List<dynamic>;
      final rawStats = data['stats'] as Map<String, dynamic>? ?? {};

      return OrganizerEventsResult(
        events: rawEvents
            .map((item) => EventModel.fromJson(item as Map<String, dynamic>))
            .toList(),
        stats: OrganizerEventsStats.fromJson(rawStats),
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<EventModel> createEvent({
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
    try {
      final formData = await _buildEventFormData(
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

      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.events,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = response.data!['data'] as Map<String, dynamic>;
      return EventModel.fromJson(data['event'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<EventModel> updateEvent(
    String eventId, {
    String? title,
    String? description,
    EventCategory? category,
    EventMode? mode,
    String? city,
    String? venue,
    String? meetingLink,
    DateTime? startDate,
    DateTime? endDate,
    int? capacity,
    PricingType? pricingType,
    num? price,
    String? currency,
    EventStatus? status,
    File? bannerFile,
    bool removeBanner = false,
  }) async {
    try {
      final map = <String, dynamic>{
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (category != null) 'category': category.apiValue,
        if (mode != null) 'mode': mode.apiValue,
        if (city != null) 'city': city,
        if (venue != null) 'venue': venue,
        if (meetingLink != null) 'meetingLink': meetingLink,
        if (startDate != null) 'startDate': startDate.toUtc().toIso8601String(),
        if (endDate != null) 'endDate': endDate.toUtc().toIso8601String(),
        if (capacity != null) 'capacity': capacity.toString(),
        if (pricingType != null) 'pricingType': pricingType.apiValue,
        if (price != null) 'price': price.toString(),
        if (currency != null) 'currency': currency,
        if (status != null) 'status': status.apiValue,
        if (removeBanner) 'removeBanner': 'true',
      };

      if (bannerFile != null) {
        map['banner'] = await MultipartFile.fromFile(
          bannerFile.path,
          filename: bannerFile.uri.pathSegments.last,
        );
      }

      final response = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.eventById(eventId),
        data: FormData.fromMap(map),
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = response.data!['data'] as Map<String, dynamic>;
      return EventModel.fromJson(data['event'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteEvent(String eventId) async {
    try {
      await _dio.delete<void>(ApiEndpoints.eventById(eventId));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<FormData> _buildEventFormData({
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
    final map = <String, dynamic>{
      'title': title,
      'description': description,
      'category': category.apiValue,
      'mode': mode.apiValue,
      'city': city,
      'venue': venue,
      'meetingLink': meetingLink,
      'startDate': startDate.toUtc().toIso8601String(),
      'endDate': endDate.toUtc().toIso8601String(),
      'capacity': capacity.toString(),
      'pricingType': pricingType.apiValue,
      'price': price.toString(),
      'currency': currency,
    };

    if (bannerFile != null) {
      map['banner'] = await MultipartFile.fromFile(
        bannerFile.path,
        filename: bannerFile.uri.pathSegments.last,
      );
    }

    return FormData.fromMap(map);
  }
}
