import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/router/route_names.dart';
import '../../events/domain/event_model.dart';
import 'providers/organizer_events_provider.dart';

class OrganizerEventsScreen extends ConsumerStatefulWidget {
  const OrganizerEventsScreen({super.key});

  @override
  ConsumerState<OrganizerEventsScreen> createState() =>
      _OrganizerEventsScreenState();
}

class _OrganizerEventsScreenState extends ConsumerState<OrganizerEventsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(organizerEventsProvider.notifier).loadEvents();
    });
  }

  Future<void> _confirmCancel(EventModel event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Event?'),
        content: Text(
          'Attendees will see "${event.title}" marked as cancelled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Event'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel Event'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(organizerEventsProvider.notifier)
        .cancelEvent(event.id);
    if (!ok && mounted) {
      _showError();
    }
  }

  Future<void> _confirmDelete(EventModel event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event?'),
        content: Text('Permanently delete "${event.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(organizerEventsProvider.notifier)
        .deleteEvent(event.id);
    if (!ok && mounted) {
      _showError();
    }
  }

  void _showError() {
    final message = ref.read(organizerEventsProvider).errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerEventsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Events'),
        actions: [
          IconButton(
            tooltip: 'Create Event',
            onPressed: () => context.goNamed(RouteNames.createEvent),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(organizerEventsProvider.notifier).loadEvents(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _StatsSummaryRow(stats: state.stats),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final filter in OrganizerEventFilter.values)
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: state.filter == filter,
                    onSelected: (_) {
                      ref
                          .read(organizerEventsProvider.notifier)
                          .loadEvents(filter: filter);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (state.isLoading && state.events.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.errorMessage != null && state.events.isEmpty)
              _ErrorEmptyBox(
                message: state.errorMessage!,
                onRetry: () =>
                    ref.read(organizerEventsProvider.notifier).loadEvents(),
              )
            else if (state.events.isEmpty)
              _EmptyEventsBox(
                filterLabel: state.filter.label,
                onCreateTap: () => context.goNamed(RouteNames.createEvent),
              )
            else
              for (final event in state.events) ...[
                _OrganizerEventCard(
                  event: event,
                  onEdit: () => context.pushNamed(
                    RouteNames.editEvent,
                    pathParameters: {'id': event.id},
                    extra: event,
                  ),
                  onCancel: event.isCancelled
                      ? null
                      : () => _confirmCancel(event),
                  onDelete: event.bookedSeats == 0
                      ? () => _confirmDelete(event)
                      : null,
                  onScanQr: () async {
                    await context.pushNamed(
                      RouteNames.qrScanner,
                      pathParameters: {'id': event.id},
                      extra: event.title,
                    );
                    if (mounted) {
                      ref.read(organizerEventsProvider.notifier).loadEvents();
                    }
                  },
                  onViewAttendees: () async {
                    await context.pushNamed(
                      RouteNames.eventAttendees,
                      pathParameters: {'id': event.id},
                      extra: event.title,
                    );
                    if (mounted) {
                      ref.read(organizerEventsProvider.notifier).loadEvents();
                    }
                  },
                ),
                const SizedBox(height: 12),
              ],
            if (state.isLoading && state.events.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatsSummaryRow extends StatelessWidget {
  const _StatsSummaryRow({required this.stats});

  final OrganizerEventsStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Total',
            value: '${stats.totalEvents}',
            icon: Icons.event_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'Upcoming',
            value: '${stats.upcomingCount}',
            icon: Icons.upcoming_rounded,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'Booked',
            value: '${stats.totalBookedSeats}',
            icon: Icons.confirmation_number_rounded,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrganizerEventCard extends StatelessWidget {
  const _OrganizerEventCard({
    required this.event,
    required this.onEdit,
    required this.onCancel,
    required this.onDelete,
    required this.onScanQr,
    required this.onViewAttendees,
  });

  final EventModel event;
  final VoidCallback onEdit;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;
  final VoidCallback onScanQr;
  final VoidCallback onViewAttendees;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFmt = DateFormat('EEE, d MMM • h:mm a');
    final imageUrl = Env.resolveMediaUrl(event.bannerUrl);
    final progress = event.capacity > 0
        ? (event.bookedSeats / event.capacity).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: imageUrl,
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(
                height: 150,
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (_, _, _) => Container(
                height: 150,
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            )
          else
            Container(
              height: 96,
              width: double.infinity,
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
              child: Icon(
                Icons.event_available_rounded,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(event.category.label),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    if (event.isCancelled)
                      Chip(
                        label: const Text('Cancelled'),
                        backgroundColor: theme.colorScheme.errorContainer,
                        visualDensity: VisualDensity.compact,
                      ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') onEdit();
                        if (value == 'cancel') onCancel?.call();
                        if (value == 'delete') onDelete?.call();
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit Event'),
                        ),
                        if (onCancel != null)
                          const PopupMenuItem(
                            value: 'cancel',
                            child: Text('Cancel Event'),
                          ),
                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete Event'),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  event.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dateFmt.format(event.startDate),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.locationLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      event.priceLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${event.bookedSeats} / ${event.capacity} seats',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onViewAttendees,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        icon: const Icon(Icons.groups_outlined, size: 18),
                        label: const Text('Attendees'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: event.isCancelled ? null : onScanQr,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 18,
                        ),
                        label: const Text('Scan QR'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyEventsBox extends StatelessWidget {
  const _EmptyEventsBox({required this.filterLabel, required this.onCreateTap});

  final String filterLabel;
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 56,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No $filterLabel events yet',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Publish your first event and start accepting QR passes.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreateTap,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create Event'),
          ),
        ],
      ),
    );
  }
}

class _ErrorEmptyBox extends StatelessWidget {
  const _ErrorEmptyBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
