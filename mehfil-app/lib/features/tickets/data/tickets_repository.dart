import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/local_prefs_service.dart';
import '../domain/ticket_model.dart';

final ticketsRepositoryProvider = Provider<TicketsRepository>((ref) {
  return TicketsRepository(
    dio: ref.watch(dioClientProvider).dio,
    prefs: ref.watch(localPrefsServiceProvider),
  );
});

class TicketsRepository {
  TicketsRepository({required Dio dio, required LocalPrefsService prefs})
    : _dio = dio,
      _prefs = prefs;

  final Dio _dio;
  final LocalPrefsService _prefs;

  Future<TicketModel> bookEvent(String eventId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.bookEvent(eventId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return TicketModel.fromJson(data['ticket'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<TicketModel>> fetchMyTickets({required String userId}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.myTickets,
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      final rawTickets = data['tickets'] as List<dynamic>? ?? const [];

      final tickets = rawTickets
          .map((item) => TicketModel.fromJson(item as Map<String, dynamic>))
          .toList();

      await saveTicketsToCache(userId, tickets);
      return tickets;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<TicketModel> fetchTicketById(String ticketId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.ticketById(ticketId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return TicketModel.fromJson(data['ticket'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<TicketModel> cancelTicket(String ticketId) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.cancelTicket(ticketId),
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      return TicketModel.fromJson(data['ticket'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> saveTicketsToCache(String userId, List<TicketModel> tickets) {
    final encoded = jsonEncode(tickets.map((t) => t.toJson()).toList());
    return _prefs.saveCachedTicketsJson(userId, encoded);
  }

  List<TicketModel> loadTicketsFromCache(String userId) {
    final raw = _prefs.getCachedTicketsJson(userId);
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => TicketModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
