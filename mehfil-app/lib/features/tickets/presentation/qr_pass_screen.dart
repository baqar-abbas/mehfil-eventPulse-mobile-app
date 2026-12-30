import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../data/tickets_repository.dart';
import '../domain/ticket_model.dart';
import 'providers/tickets_provider.dart';

class QrPassScreen extends ConsumerStatefulWidget {
  const QrPassScreen({
    required this.ticketId,
    this.initialTicket,
    super.key,
  });

  final String ticketId;
  final TicketModel? initialTicket;

  @override
  ConsumerState<QrPassScreen> createState() => _QrPassScreenState();
}

class _QrPassScreenState extends ConsumerState<QrPassScreen> {
  TicketModel? _ticket;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ticket =
        widget.initialTicket ??
        ref.read(ticketsProvider.notifier).findCachedById(widget.ticketId);
    _isLoading = _ticket == null;
    Future.microtask(_refreshFromServer);
  }

  Future<void> _refreshFromServer() async {
    try {
      final fresh = await ref
          .read(ticketsRepositoryProvider)
          .fetchTicketById(widget.ticketId);
      if (!mounted) return;
      setState(() {
        _ticket = fresh;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // Keep showing cached pass if offline!
      setState(() {
        _isLoading = false;
        if (_ticket == null) _errorMessage = e.message;
      });
    }
  }

  Future<void> _confirmCancel() async {
    final ticket = _ticket;
    if (ticket == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Ticket?'),
        content: Text(
          'Your seat for "${ticket.event.title}" will be released and this QR code will become invalid.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Pass'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel Ticket'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final cancelled = await ref
        .read(ticketsProvider.notifier)
        .cancelTicket(ticket.id);
    if (!mounted) return;

    if (cancelled != null) {
      setState(() => _ticket = cancelled);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ticket cancelled')),
      );
    } else {
      final err = ref.read(ticketsProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Could not cancel ticket')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCancelling = ref.watch(ticketsProvider.select((s) => s.isCancelling));

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('QR Entry Pass')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _ticket == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('QR Entry Pass')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage ?? 'Pass not found'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _refreshFromServer,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final ticket = _ticket!;
    final dateFmt = DateFormat('EEE, d MMM yyyy • h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Entry Pass'),
        actions: [
          IconButton(
            tooltip: 'View Event',
            onPressed: () => context.pushNamed(
              RouteNames.eventDetail,
              pathParameters: {'id': ticket.event.id},
            ),
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Chip(
                      label: Text(ticket.status.label.toUpperCase()),
                      avatar: Icon(
                        ticket.isValid
                            ? Icons.verified_rounded
                            : ticket.isCheckedIn
                            ? Icons.task_alt_rounded
                            : Icons.cancel_outlined,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ticket.event.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hosted by ${ticket.event.organizerName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Opacity(
                        opacity: ticket.isCancelled ? 0.35 : 1.0,
                        child: QrImageView(
                          data: ticket.qrToken,
                          version: QrVersions.auto,
                          size: 210,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      ticket.ticketCode,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ticket.paymentDisplayLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Divider(height: 28),
                    _PassInfoRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Attendee',
                      value: ticket.attendeeName,
                    ),
                    const SizedBox(height: 10),
                    _PassInfoRow(
                      icon: Icons.schedule_rounded,
                      label: 'When',
                      value: dateFmt.format(ticket.event.startDate),
                    ),
                    const SizedBox(height: 10),
                    _PassInfoRow(
                      icon: Icons.place_outlined,
                      label: 'Where',
                      value: ticket.event.locationLabel,
                    ),
                    if (!ticket.isCancelled &&
                        ticket.event.meetingLink.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _PassInfoRow(
                        icon: Icons.videocam_outlined,
                        label: 'Meeting Link',
                        value: ticket.event.meetingLink,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (ticket.isValid && !ticket.event.isPast) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: isCancelling ? null : _confirmCancel,
                icon: const Icon(Icons.cancel_outlined),
                label: isCancelling
                    ? const Text('Cancelling...')
                    : const Text('Cancel Ticket'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PassInfoRow extends StatelessWidget {
  const _PassInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
