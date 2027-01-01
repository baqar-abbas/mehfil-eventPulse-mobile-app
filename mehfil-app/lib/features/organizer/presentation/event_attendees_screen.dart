import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../../tickets/domain/ticket_model.dart';
import '../data/organizer_check_in_repository.dart';
import '../domain/check_in_models.dart';

class EventAttendeesScreen extends ConsumerStatefulWidget {
  const EventAttendeesScreen({
    required this.eventId,
    this.eventTitle,
    super.key,
  });

  final String eventId;
  final String? eventTitle;

  @override
  ConsumerState<EventAttendeesScreen> createState() =>
      _EventAttendeesScreenState();
}

class _EventAttendeesScreenState extends ConsumerState<EventAttendeesScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  EventAttendeesResult? _result;
  TicketStatus? _statusFilter;
  bool _isLoading = true;
  String? _checkingInTicketId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadAttendees);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAttendees() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ref
          .read(organizerCheckInRepositoryProvider)
          .fetchEventAttendees(
            widget.eventId,
            q: _searchController.text,
            status: _statusFilter,
          );
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _loadAttendees();
    });
  }

  Future<void> _manualCheckIn(TicketModel ticket) async {
    setState(() => _checkingInTicketId = ticket.id);
    final repo = ref.read(organizerCheckInRepositoryProvider);

    try {
      final res = await repo.checkIn(
        eventId: widget.eventId,
        ticketCode: ticket.ticketCode,
      );
      if (!mounted) return;

      if (res.paymentPending) {
        setState(() => _checkingInTicketId = null);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Collect Payment at Venue'),
            content: Text(
              'Confirm you collected ${ticket.paymentDisplayLabel} from ${ticket.attendeeName} (${ticket.ticketCode})?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Confirm & Check In'),
              ),
            ],
          ),
        );

        if (confirmed != true || !mounted) return;
        setState(() => _checkingInTicketId = ticket.id);
        await repo.checkIn(
          eventId: widget.eventId,
          ticketCode: ticket.ticketCode,
          confirmPayment: true,
        );
      }

      if (!mounted) return;
      setState(() => _checkingInTicketId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${ticket.attendeeName} checked in!')),
      );
      await _loadAttendees();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _checkingInTicketId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _showAttendeeDetails(TicketModel ticket) async {
    final theme = Theme.of(context);
    final fullDateFmt = DateFormat('EEE, d MMM yyyy • h:mm a');
    final initial = ticket.attendeeName.trim().isNotEmpty
        ? ticket.attendeeName.trim()[0].toUpperCase()
        : 'A';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      initial,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.attendeeName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ticket.ticketCode,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(ticket.status.label),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const Divider(height: 24),
              _AttendeeDetailRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: ticket.attendeeEmail.isNotEmpty
                    ? ticket.attendeeEmail
                    : 'Not provided',
              ),
              const SizedBox(height: 10),
              _AttendeeDetailRow(
                icon: Icons.location_city_outlined,
                label: 'City',
                value: ticket.attendeeCity.isNotEmpty
                    ? ticket.attendeeCity
                    : 'Not specified',
              ),
              const SizedBox(height: 10),
              _AttendeeDetailRow(
                icon: Icons.event_note_outlined,
                label: 'Booked At',
                value: fullDateFmt.format(ticket.createdAt),
              ),
              const SizedBox(height: 10),
              _AttendeeDetailRow(
                icon: Icons.payments_outlined,
                label: 'Payment',
                value: ticket.paymentDisplayLabel,
              ),
              if (ticket.checkedInAt != null) ...[
                const SizedBox(height: 10),
                _AttendeeDetailRow(
                  icon: Icons.task_alt_rounded,
                  label: 'Checked In',
                  value: fullDateFmt.format(ticket.checkedInAt!),
                ),
              ],
              if (ticket.cancelledAt != null) ...[
                const SizedBox(height: 10),
                _AttendeeDetailRow(
                  icon: Icons.cancel_outlined,
                  label: 'Cancelled',
                  value: fullDateFmt.format(ticket.cancelledAt!),
                ),
              ],
              const SizedBox(height: 20),
              if (ticket.isValid) ...[
                FilledButton.icon(
                  onPressed: _checkingInTicketId == ticket.id
                      ? null
                      : () {
                          Navigator.of(sheetContext).pop();
                          _manualCheckIn(ticket);
                        },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Check In Attendee'),
                ),
                const SizedBox(height: 8),
              ],
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = _result?.stats ?? const AttendeeStats();
    final progress = stats.bookedSeats > 0
        ? (stats.checkedInCount / stats.bookedSeats).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.eventTitle ?? 'Attendees'),
        actions: [
          IconButton(
            tooltip: 'Open QR Scanner',
            onPressed: () async {
              await context.pushNamed(
                RouteNames.qrScanner,
                pathParameters: {'id': widget.eventId},
                extra: widget.eventTitle,
              );
              if (mounted) _loadAttendees();
            },
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Checked In: ${stats.checkedInCount} / ${stats.bookedSeats}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (stats.totalCollected > 0)
                          Text(
                            'Collected: ${stats.currency} ${stats.totalCollected}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: progress),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search name, email, or ticket code...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _loadAttendees();
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _statusFilter == null,
                    onSelected: (_) {
                      setState(() => _statusFilter = null);
                      _loadAttendees();
                    },
                  ),
                ),
                for (final st in TicketStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(st.label),
                      selected: _statusFilter == st,
                      onSelected: (_) {
                        setState(
                          () => _statusFilter = _statusFilter == st ? null : st,
                        );
                        _loadAttendees();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadAttendees,
              child: _buildBody(theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading && _result == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _result == null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Column(
              children: [
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loadAttendees,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final attendees = _result?.attendees ?? const [];
    if (attendees.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Text(
              'No matching attendees found.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      );
    }

    final timeFmt = DateFormat('d MMM, h:mm a');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: attendees.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ticket = attendees[index];
        final isBusy = _checkingInTicketId == ticket.id;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: () => _showAttendeeDetails(ticket),
            title: Text(
              ticket.attendeeName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${ticket.ticketCode} • ${ticket.paymentDisplayLabel}'
              '${ticket.checkedInAt != null ? '\nChecked in: ${timeFmt.format(ticket.checkedInAt!)}' : ''}',
            ),
            isThreeLine: ticket.checkedInAt != null,
            trailing: ticket.isValid
                ? FilledButton(
                    onPressed: isBusy ? null : () => _manualCheckIn(ticket),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                    ),
                    child: isBusy
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Check In'),
                  )
                : Chip(
                    label: Text(ticket.status.label),
                    visualDensity: VisualDensity.compact,
                  ),
          ),
        );
      },
    );
  }
}

class _AttendeeDetailRow extends StatelessWidget {
  const _AttendeeDetailRow({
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
          width: 86,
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
