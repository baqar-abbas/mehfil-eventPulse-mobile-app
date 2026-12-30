import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/router/route_names.dart';
import '../domain/ticket_model.dart';
import 'providers/tickets_provider.dart';

class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  int _selectedTab = 0; // 0 = Upcoming, 1 = Past & Cancelled

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(ticketsProvider.notifier).loadMyTickets();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ticketsProvider);
    final theme = Theme.of(context);

    final upcoming = state.tickets.where((t) => !t.isPastOrInactive).toList();
    final past = state.tickets.where((t) => t.isPastOrInactive).toList();
    final visibleTickets = _selectedTab == 0 ? upcoming : past;

    return Scaffold(
      appBar: AppBar(title: const Text('My Tickets')),
      body: Column(
        children: [
          if (state.isOfflineFallback)
            Container(
              width: double.infinity,
              color: theme.colorScheme.secondaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 18,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline mode — showing saved QR passes',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text('Upcoming (${upcoming.length})'),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Past & Cancelled (${past.length})'),
                ),
              ],
              selected: {_selectedTab},
              onSelectionChanged: (val) {
                setState(() => _selectedTab = val.first);
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(ticketsProvider.notifier).loadMyTickets(),
              child: _buildList(state, visibleTickets, theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    TicketsState state,
    List<TicketModel> tickets,
    ThemeData theme,
  ) {
    if (state.isLoading && state.tickets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.tickets.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Column(
              children: [
                Text(state.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(ticketsProvider.notifier).loadMyTickets(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (tickets.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Column(
              children: [
                Icon(
                  Icons.confirmation_number_outlined,
                  size: 56,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  _selectedTab == 0
                      ? 'No upcoming tickets'
                      : 'No past or cancelled tickets',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  _selectedTab == 0
                      ? 'Explore events and book your QR entry pass!'
                      : 'Your attended or cancelled passes will appear here.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_selectedTab == 0) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.goNamed(RouteNames.explore),
                    child: const Text('Explore Events'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: tickets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final ticket = tickets[index];
        return _TicketCard(
          ticket: ticket,
          onTap: () => context.pushNamed(
            RouteNames.qrPass,
            pathParameters: {'id': ticket.id},
            extra: ticket,
          ),
        );
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onTap});

  final TicketModel ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFmt = DateFormat('EEE, d MMM • h:mm a');
    final bannerUrl = Env.resolveMediaUrl(ticket.event.bannerUrl);

    final (statusBg, statusFg) = switch (ticket.status) {
      TicketStatus.valid => (
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
      TicketStatus.checkedIn => (
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
      TicketStatus.cancelled => (
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
      ),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: bannerUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: bannerUrl,
                        width: 72,
                        height: 84,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => Container(
                          width: 72,
                          height: 84,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, _, _) => Container(
                          width: 72,
                          height: 84,
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.confirmation_number_outlined),
                        ),
                      )
                    : Container(
                        width: 72,
                        height: 84,
                        color: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 36,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ticket.status.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusFg,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ticket.ticketCode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ticket.event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateFmt.format(ticket.event.startDate),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ticket.paymentDisplayLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
