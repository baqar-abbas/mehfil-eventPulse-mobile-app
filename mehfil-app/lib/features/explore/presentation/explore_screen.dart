import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/route_names.dart';
import '../../events/domain/event_model.dart';
import '../../events/presentation/providers/explore_provider.dart';
import '../../events/presentation/widgets/event_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    Future.microtask(() {
      ref.read(exploreProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 250) {
      ref.read(exploreProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref.read(exploreProvider.notifier).setSearchQuery(value);
    });
  }

  Future<void> _openCityPicker(List<String> availableCities) async {
    final cities = {
      ...availableCities,
      'Lahore',
      'Karachi',
      'Islamabad',
      'Rawalpindi',
      'Dubai',
      'London',
      'Online',
    }.toList()..sort();

    final current = ref.read(exploreProvider).selectedCity;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Filter by City',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    leading: const Icon(Icons.public_rounded),
                    title: const Text('All Cities'),
                    trailing: current == null ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(context).pop(''),
                  ),
                  for (final city in cities)
                    ListTile(
                      leading: const Icon(Icons.location_city_outlined),
                      title: Text(city),
                      trailing: current?.toLowerCase() == city.toLowerCase()
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.of(context).pop(city),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (chosen == null || !mounted) return;
    await ref
        .read(exploreProvider.notifier)
        .setCity(chosen.isEmpty ? null : chosen);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Events'),
        actions: [
          if (state.hasActiveFilters)
            TextButton(
              onPressed: () {
                _searchController.clear();
                ref.read(exploreProvider.notifier).clearAllFilters();
              },
              child: const Text('Reset'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search tech, university, city, venue...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  avatar: const Icon(Icons.location_on_outlined, size: 18),
                  label: Text(state.selectedCity ?? 'All Cities'),
                  onPressed: () => _openCityPicker(state.availableCities),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Following'),
                  selected: state.followingOnly,
                  onSelected: (_) =>
                      ref.read(exploreProvider.notifier).toggleFollowingOnly(),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Free'),
                  selected: state.selectedPricing == PricingType.free,
                  onSelected: (selected) => ref
                      .read(exploreProvider.notifier)
                      .setPricing(selected ? PricingType.free : null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pay at Venue'),
                  selected: state.selectedPricing == PricingType.payAtVenue,
                  onSelected: (selected) => ref
                      .read(exploreProvider.notifier)
                      .setPricing(selected ? PricingType.payAtVenue : null),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: state.selectedCategory == null,
                    onSelected: (_) =>
                        ref.read(exploreProvider.notifier).setCategory(null),
                  ),
                ),
                for (final category in EventCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(category.label),
                      selected: state.selectedCategory == category,
                      onSelected: (_) => ref
                          .read(exploreProvider.notifier)
                          .setCategory(
                            state.selectedCategory == category
                                ? null
                                : category,
                          ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(exploreProvider.notifier).loadInitial(),
              child: _buildFeedBody(state, theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedBody(ExploreState state, ThemeData theme) {
    if (state.isLoading && state.events.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.events.isEmpty) {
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
                      ref.read(exploreProvider.notifier).loadInitial(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (state.events.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Column(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 56,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  'No matching events found',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  state.followingOnly
                      ? 'Follow organizers to see their upcoming events here.'
                      : 'Try clearing some filters or switching cities.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (state.hasActiveFilters) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      ref.read(exploreProvider.notifier).clearAllFilters();
                    },
                    child: const Text('Clear Filters'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: state.events.length + (state.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= state.events.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final event = state.events[index];
        return EventCard(
          event: event,
          onTap: () => context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': event.id},
          ),
        );
      },
    );
  }
}
