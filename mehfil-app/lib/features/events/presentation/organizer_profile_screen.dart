import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/route_names.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/events_repository.dart';
import '../domain/event_detail_model.dart';
import 'providers/explore_provider.dart';
import 'widgets/event_card.dart';

class OrganizerProfileScreen extends ConsumerStatefulWidget {
  const OrganizerProfileScreen({required this.organizerId, super.key});

  final String organizerId;

  @override
  ConsumerState<OrganizerProfileScreen> createState() =>
      _OrganizerProfileScreenState();
}

class _OrganizerProfileScreenState
    extends ConsumerState<OrganizerProfileScreen> {
  OrganizerPublicProfile? _profile;
  bool _isLoading = true;
  bool _isToggling = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadProfile);
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .fetchOrganizerProfile(widget.organizerId);
      if (!mounted) return;
      setState(() {
        _profile = result;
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
    final profile = _profile;
    if (profile == null || _isToggling) return;

    setState(() => _isToggling = true);
    try {
      final result = await ref
          .read(eventsRepositoryProvider)
          .toggleFollowOrganizer(widget.organizerId);

      if (!mounted) return;
      setState(() {
        _profile = profile.copyWith(
          isFollowed: result.isFollowed,
          followerCount: result.followerCount,
        );
        _isToggling = false;
      });

      if (ref.read(exploreProvider).followingOnly) {
        await ref.read(exploreProvider.notifier).loadInitial();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isToggling = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUserId = ref.watch(authProvider.select((s) => s.user?.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Organizer')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null || _profile == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_errorMessage ?? 'Organizer not found'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _loadProfile,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            _profile!.organizer.displayName.isNotEmpty
                                ? _profile!.organizer.displayName[0]
                                      .toUpperCase()
                                : 'O',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _profile!.organizer.displayName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hosted by ${_profile!.organizer.name}'
                          '${_profile!.organizer.city.isNotEmpty ? ' • ${_profile!.organizer.city}' : ''}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${_profile!.followerCount} ${_profile!.followerCount == 1 ? 'Follower' : 'Followers'}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (currentUserId != _profile!.organizer.id) ...[
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _isToggling ? null : _toggleFollow,
                            icon: Icon(
                              _profile!.isFollowed
                                  ? Icons.check_rounded
                                  : Icons.person_add_alt_1_rounded,
                            ),
                            label: Text(
                              _profile!.isFollowed ? 'Following' : 'Follow',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Upcoming Events (${_profile!.upcomingEvents.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (_profile!.upcomingEvents.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No upcoming events published right now.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final event in _profile!.upcomingEvents) ...[
                    EventCard(
                      event: event,
                      onTap: () => context.pushNamed(
                        RouteNames.eventDetail,
                        pathParameters: {'id': event.id},
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
    );
  }
}
