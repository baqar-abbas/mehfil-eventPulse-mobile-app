import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../tickets/presentation/providers/tickets_provider.dart';
import '../data/events_repository.dart';
import '../domain/event_detail_model.dart';
import '../domain/event_model.dart';
import 'providers/explore_provider.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  EventDetailResult? _detail;
  bool _isLoading = true;
  bool _isTogglingFollow = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadDetail);
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .fetchEventDetail(widget.eventId);
      if (!mounted) return;
      setState(() {
        _detail = result;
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

  Future<void> _toggleFollow() async {
    final detail = _detail;
    if (detail == null || _isTogglingFollow) return;

    setState(() => _isTogglingFollow = true);

    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .toggleFollowOrganizer(detail.event.organizer.id);

      if (!mounted) return;
      setState(() {
        _detail = detail.copyWith(
          isFollowed: result.isFollowed,
          followerCount: result.followerCount,
        );
        _isTogglingFollow = false;
      });

      if (ref.read(exploreProvider).followingOnly) {
        await ref.read(exploreProvider.notifier).loadInitial();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingFollow = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openBookingSheet(EventDetailResult detail) async {
    final event = detail.event;
    final theme = Theme.of(context);
    final dateFmt = DateFormat('EEE, d MMM yyyy • h:mm a');
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Confirm Your Seat',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                event.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${dateFmt.format(event.startDate)} • ${event.locationLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      event.isFree ? 'Free RSVP' : 'Pay at Venue',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      event.isFree ? 'PKR 0' : event.priceLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (!event.isFree) ...[
                const SizedBox(height: 10),
                Text(
                  'Your QR pass will be issued now. Pay the amount at the entrance desk during check-in.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Confirm & Get QR Pass'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final ticket = await ref.read(ticketsProvider.notifier).bookEvent(event.id);
    if (!mounted) return;
    if (ticket == null) {
      final err = ref.read(ticketsProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Could not book ticket')),
      );
      return;
    }
    await _loadDetail();
    await ref.read(exploreProvider.notifier).loadInitial();
    if (!mounted) return;
    await context.pushNamed(
      RouteNames.qrPass,
      pathParameters: {'id': ticket.id},
      extra: ticket,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authProvider.select((s) => s.user));
    final currentUserId = currentUser?.id;
    final isOrganizerAccount = currentUser?.isOrganizer ?? false;
    final isBooking = ref.watch(ticketsProvider.select((s) => s.isBooking));

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _detail == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Event Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage ?? 'Could not load event'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loadDetail,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final detail = _detail!;
    final event = detail.event;
    final imageUrl = Env.resolveMediaUrl(event.bannerUrl);
    final dateFmt = DateFormat('EEE, d MMM yyyy • h:mm a');
    final isOwnEvent = currentUserId == event.organizer.id;
    final isSoldOut = event.remainingSeats == 0;
    final progress = event.capacity > 0
        ? (event.bookedSeats / event.capacity).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Event Details')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (imageUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: imageUrl,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(
                height: 220,
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(child: CircularProgressIndicator()),
              ),
              errorWidget: (_, _, _) => Container(
                height: 220,
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.broken_image_outlined, size: 48),
                ),
              ),
            )
          else
            Container(
              height: 160,
              width: double.infinity,
              color: theme.colorScheme.primaryContainer,
              child: Icon(
                event.mode == EventMode.online
                    ? Icons.videocam_rounded
                    : Icons.celebration_rounded,
                size: 56,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(label: Text(event.category.label)),
                    Chip(label: Text(event.mode.label)),
                    if (event.isCancelled)
                      Chip(
                        label: const Text('Cancelled'),
                        backgroundColor: theme.colorScheme.errorContainer,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  event.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Starts: ${dateFmt.format(event.startDate)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ends:   ${dateFmt.format(event.endDate)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            Icon(
                              event.mode == EventMode.online
                                  ? Icons.videocam_outlined
                                  : Icons.location_on_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                event.mode == EventMode.online
                                    ? (event.meetingLink.isNotEmpty
                                          ? event.meetingLink
                                          : 'Online link unlocked after booking')
                                    : event.locationLabel,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Seat Availability',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${event.remainingSeats} / ${event.capacity} left',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: isSoldOut
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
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
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    onTap: () async {
                      await context.pushNamed(
                        RouteNames.organizerProfile,
                        pathParameters: {'id': event.organizer.id},
                      );
                      if (mounted) _loadDetail();
                    },
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        event.organizer.displayName.isNotEmpty
                            ? event.organizer.displayName[0].toUpperCase()
                            : 'O',
                      ),
                    ),
                    title: Text(
                      event.organizer.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${detail.followerCount} ${detail.followerCount == 1 ? 'follower' : 'followers'}'
                      '${event.organizer.city.isNotEmpty ? ' • ${event.organizer.city}' : ''}',
                    ),
                    trailing: isOwnEvent
                        ? null
                        : OutlinedButton(
                            onPressed: _isTogglingFollow ? null : _toggleFollow,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                            ),
                            child: Text(
                              detail.isFollowed ? 'Following' : 'Follow',
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'About this Event',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(event.description, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.isFree ? 'Free Entry' : 'Pay at Venue',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      event.priceLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: isBooking
                      ? null
                      : isOrganizerAccount
                      ? null
                      : detail.hasBooked
                      ? () => context.goNamed(RouteNames.myTickets)
                      : (event.isCancelled ||
                            event.isPast ||
                            isSoldOut ||
                            isOwnEvent)
                      ? null
                      : () => _openBookingSheet(detail),
                  child: isBooking
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          isOwnEvent
                              ? 'Your Event'
                              : isOrganizerAccount
                              ? 'Attendee Only'
                              : detail.hasBooked
                              ? 'View My Tickets'
                              : event.isCancelled
                              ? 'Cancelled'
                              : event.isPast
                              ? 'Event Ended'
                              : isSoldOut
                              ? 'Sold Out'
                              : 'Book Seat',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
