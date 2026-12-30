import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../tickets/domain/ticket_model.dart';
import '../domain/check_in_models.dart';

final organizerCheckInRepositoryProvider = Provider<OrganizerCheckInRepository>((
  ref,
) {
  return OrganizerCheckInRepository(ref.watch(dioClientProvider).dio);
});

class OrganizerCheckInRepository {
  OrganizerCheckInRepository(this._dio);

  final Dio _dio;

  Future<CheckInResult> checkIn({
    required String eventId,
    String? qrToken,
    String? ticketCode,
    bool confirmPayment = false,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.checkInEvent(eventId),
        data: {
          'qrToken': ?qrToken,
          'ticketCode': ?ticketCode,
          'confirmPayment': confirmPayment,
        },
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return CheckInResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<EventAttendeesResult> fetchEventAttendees(
    String eventId, {
    String? q,
    TicketStatus? status,
  }) async {
    try {
      final trimmedQuery = q?.trim();
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.eventAttendees(eventId),
        queryParameters: {
          if (trimmedQuery != null && trimmedQuery.isNotEmpty) 'q': trimmedQuery,
          'status': ?status?.apiValue,
        },
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return EventAttendeesResult.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
