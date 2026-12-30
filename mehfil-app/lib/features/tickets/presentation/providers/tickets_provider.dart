import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/tickets_repository.dart';
import '../../domain/ticket_model.dart';

class TicketsState {
  const TicketsState({
    this.tickets = const [],
    this.isLoading = false,
    this.isBooking = false,
    this.isCancelling = false,
    this.isOfflineFallback = false,
    this.errorMessage,
  });

  final List<TicketModel> tickets;
  final bool isLoading;
  final bool isBooking;
  final bool isCancelling;
  final bool isOfflineFallback;
  final String? errorMessage;

  TicketsState copyWith({
    List<TicketModel>? tickets,
    bool? isLoading,
    bool? isBooking,
    bool? isCancelling,
    bool? isOfflineFallback,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TicketsState(
      tickets: tickets ?? this.tickets,
      isLoading: isLoading ?? this.isLoading,
      isBooking: isBooking ?? this.isBooking,
      isCancelling: isCancelling ?? this.isCancelling,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final ticketsProvider = NotifierProvider<TicketsNotifier, TicketsState>(
  TicketsNotifier.new,
);

class TicketsNotifier extends Notifier<TicketsState> {
  @override
  TicketsState build() => const TicketsState();

  String get _userId => ref.read(authProvider).user?.id ?? '';

  Future<void> loadMyTickets() async {
    final userId = _userId;
    if (userId.isEmpty) return;

    state = state.copyWith(
      isLoading: true,
      isOfflineFallback: false,
      clearError: true,
    );

    final repo = ref.read(ticketsRepositoryProvider);
    try {
      final tickets = await repo.fetchMyTickets(userId: userId);
      state = state.copyWith(
        tickets: tickets,
        isLoading: false,
        isOfflineFallback: false,
      );
    } on ApiException catch (e) {
      final cached = repo.loadTicketsFromCache(userId);
      if (cached.isNotEmpty) {
        state = state.copyWith(
          tickets: cached,
          isLoading: false,
          isOfflineFallback: true,
          clearError: true,
        );
      } else {
        state = state.copyWith(isLoading: false, errorMessage: e.message);
      }
    }
  }

  Future<TicketModel?> bookEvent(String eventId) async {
    state = state.copyWith(isBooking: true, clearError: true);
    final repo = ref.read(ticketsRepositoryProvider);

    try {
      final ticket = await repo.bookEvent(eventId);
      final updated = [ticket, ...state.tickets];
      await repo.saveTicketsToCache(_userId, updated);

      state = state.copyWith(
        tickets: updated,
        isBooking: false,
        isOfflineFallback: false,
      );
      return ticket;
    } on ApiException catch (e) {
      state = state.copyWith(isBooking: false, errorMessage: e.message);
      return null;
    }
  }

  Future<TicketModel?> cancelTicket(String ticketId) async {
    state = state.copyWith(isCancelling: true, clearError: true);
    final repo = ref.read(ticketsRepositoryProvider);

    try {
      final updatedTicket = await repo.cancelTicket(ticketId);
      final updatedList = state.tickets
          .map((t) => t.id == ticketId ? updatedTicket : t)
          .toList();
      await repo.saveTicketsToCache(_userId, updatedList);

      state = state.copyWith(tickets: updatedList, isCancelling: false);
      return updatedTicket;
    } on ApiException catch (e) {
      state = state.copyWith(isCancelling: false, errorMessage: e.message);
      return null;
    }
  }

  TicketModel? findCachedById(String ticketId) {
    for (final t in state.tickets) {
      if (t.id == ticketId) return t;
    }
    final cached = ref
        .read(ticketsRepositoryProvider)
        .loadTicketsFromCache(_userId);
    for (final t in cached) {
      if (t.id == ticketId) return t;
    }
    return null;
  }
}
