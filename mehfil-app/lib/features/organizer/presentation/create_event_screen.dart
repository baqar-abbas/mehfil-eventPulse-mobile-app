import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/router/route_names.dart';
import '../../events/domain/event_model.dart';
import 'providers/organizer_events_provider.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({this.initialEvent, this.eventId, super.key});

  final EventModel? initialEvent;
  final String? eventId;

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController();
  final _venueController = TextEditingController();
  final _meetingLinkController = TextEditingController();
  final _capacityController = TextEditingController(text: '100');
  final _priceController = TextEditingController();

  EventModel? _editingEvent;
  EventCategory _category = EventCategory.tech;
  EventMode _mode = EventMode.inPerson;
  PricingType _pricingType = PricingType.free;
  String _currency = 'PKR';

  late DateTime _startDate;
  late DateTime _endDate;
  File? _pickedBanner;
  bool _removeExistingBanner = false;

  static const _currencies = ['PKR', 'USD', 'AED', 'GBP'];

  @override
  void initState() {
    super.initState();
    final existing =
        widget.initialEvent ??
        (widget.eventId != null
            ? ref
                  .read(organizerEventsProvider.notifier)
                  .findById(widget.eventId!)
            : null);

    if (existing != null) {
      _editingEvent = existing;
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _category = existing.category;
      _mode = existing.mode;
      _cityController.text = existing.city;
      _venueController.text = existing.venue;
      _meetingLinkController.text = existing.meetingLink;
      _startDate = existing.startDate;
      _endDate = existing.endDate;
      _capacityController.text = existing.capacity.toString();
      _pricingType = existing.pricingType;
      _currency = _currencies.contains(existing.currency)
          ? existing.currency
          : 'PKR';
      if (existing.price > 0) {
        _priceController.text = existing.price.toString();
      }
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 18, 0);
      _endDate = _startDate.add(const Duration(hours: 2));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _venueController.dispose();
    _meetingLinkController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  bool get _isEditing => _editingEvent != null;

  Future<void> _pickBanner() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedBanner = File(picked.path);
      _removeExistingBanner = false;
    });
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final earliestAllowed = DateTime.now().subtract(const Duration(days: 1));
    final firstDate = initial.isBefore(earliestAllowed)
        ? initial
        : earliestAllowed;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (isStart) {
        _startDate = selected;
        if (!_endDate.isAfter(_startDate)) {
          _endDate = _startDate.add(const Duration(hours: 2));
        }
      } else {
        _endDate = selected;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_endDate.isAfter(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End date/time must be after start date/time'),
        ),
      );
      return;
    }

    final capacity = int.parse(_capacityController.text.trim());
    final price = _pricingType == PricingType.payAtVenue
        ? num.parse(_priceController.text.trim())
        : 0;

    final notifier = ref.read(organizerEventsProvider.notifier);
    final success = _isEditing
        ? await notifier.updateEvent(
            _editingEvent!.id,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            category: _category,
            mode: _mode,
            city: _cityController.text.trim(),
            venue: _venueController.text.trim(),
            meetingLink: _meetingLinkController.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
            capacity: capacity,
            pricingType: _pricingType,
            price: price,
            currency: _currency,
            bannerFile: _pickedBanner,
            removeBanner: _removeExistingBanner,
          )
        : await notifier.createEvent(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            category: _category,
            mode: _mode,
            city: _cityController.text.trim(),
            venue: _venueController.text.trim(),
            meetingLink: _meetingLinkController.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
            capacity: capacity,
            pricingType: _pricingType,
            price: price,
            currency: _currency,
            bannerFile: _pickedBanner,
          );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Event updated!' : 'Event published!'),
        ),
      );
      if (_isEditing) {
        context.pop();
      } else {
        context.goNamed(RouteNames.organizerEvents);
      }
    } else {
      final err = ref.read(organizerEventsProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSubmitting = ref.watch(
      organizerEventsProvider.select((s) => s.isSubmitting),
    );
    final dateFmt = DateFormat('EEE, d MMM yyyy • h:mm a');
    final existingBannerUrl = _removeExistingBanner
        ? ''
        : Env.resolveMediaUrl(_editingEvent?.bannerUrl ?? '');

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Event' : 'Create Event')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BannerPickerCard(
                  pickedBanner: _pickedBanner,
                  existingBannerUrl: existingBannerUrl,
                  onPick: isSubmitting ? null : _pickBanner,
                  onRemove:
                      (_pickedBanner != null || existingBannerUrl.isNotEmpty)
                      ? () {
                          setState(() {
                            _pickedBanner = null;
                            _removeExistingBanner = true;
                          });
                        }
                      : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Event Title',
                    hintText: 'e.g. Flutter Lahore Dev Meetup',
                  ),
                  validator: (v) {
                    if ((v?.trim().length ?? 0) < 3) {
                      return 'Title must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText:
                        'Agenda, speakers, what attendees should bring...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) {
                    if ((v?.trim().length ?? 0) < 10) {
                      return 'Description must be at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  'Category',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final cat in EventCategory.values)
                      ChoiceChip(
                        label: Text(cat.label),
                        selected: _category == cat,
                        onSelected: isSubmitting
                            ? null
                            : (_) => setState(() => _category = cat),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Event Mode',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<EventMode>(
                  segments: const [
                    ButtonSegment(
                      value: EventMode.inPerson,
                      icon: Icon(Icons.location_on_outlined),
                      label: Text('In-Person'),
                    ),
                    ButtonSegment(
                      value: EventMode.online,
                      icon: Icon(Icons.videocam_outlined),
                      label: Text('Online'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: isSubmitting
                      ? null
                      : (val) => setState(() => _mode = val.first),
                ),
                const SizedBox(height: 16),
                if (_mode == EventMode.inPerson) ...[
                  TextFormField(
                    controller: _cityController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'City',
                      hintText: 'e.g. Lahore, Karachi, Islamabad',
                    ),
                    validator: (v) {
                      if (_mode == EventMode.inPerson &&
                          (v?.trim().isEmpty ?? true)) {
                        return 'City is required for in-person events';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _venueController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Venue / Address',
                      hintText: 'e.g. Auditorium B, FAST NUCES',
                    ),
                    validator: (v) {
                      if (_mode == EventMode.inPerson &&
                          (v?.trim().isEmpty ?? true)) {
                        return 'Venue is required for in-person events';
                      }
                      return null;
                    },
                  ),
                ] else
                  TextFormField(
                    controller: _meetingLinkController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Meeting Link (Optional)',
                      hintText: 'https://meet.google.com/...',
                    ),
                  ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Starts'),
                  subtitle: Text(dateFmt.format(_startDate)),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: isSubmitting
                      ? null
                      : () => _pickDateTime(isStart: true),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  leading: const Icon(Icons.event_available_rounded),
                  title: const Text('Ends'),
                  subtitle: Text(dateFmt.format(_endDate)),
                  trailing: const Icon(Icons.edit_calendar_outlined),
                  onTap: isSubmitting
                      ? null
                      : () => _pickDateTime(isStart: false),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _capacityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Seat Capacity',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  validator: (v) {
                    final parsed = int.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 1) {
                      return 'Enter a valid seat count (1 or more)';
                    }
                    final minBooked = _editingEvent?.bookedSeats ?? 0;
                    if (parsed < minBooked) {
                      return 'Cannot be less than $minBooked booked seats';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'Ticketing & Pricing',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<PricingType>(
                  segments: const [
                    ButtonSegment(
                      value: PricingType.free,
                      icon: Icon(Icons.confirmation_number_outlined),
                      label: Text('Free RSVP'),
                    ),
                    ButtonSegment(
                      value: PricingType.payAtVenue,
                      icon: Icon(Icons.payments_outlined),
                      label: Text('Pay at Venue'),
                    ),
                  ],
                  selected: {_pricingType},
                  onSelectionChanged: isSubmitting
                      ? null
                      : (val) => setState(() => _pricingType = val.first),
                ),
                if (_pricingType == PricingType.payAtVenue) ...[
                  const SizedBox(height: 14),
                  SegmentedButton<String>(
                    segments: [
                      for (final c in _currencies)
                        ButtonSegment(value: c, label: Text(c)),
                    ],
                    selected: {_currency},
                    onSelectionChanged: isSubmitting
                        ? null
                        : (val) => setState(() => _currency = val.first),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Ticket Price ($_currency)',
                      prefixIcon: const Icon(Icons.sell_outlined),
                    ),
                    validator: (v) {
                      if (_pricingType != PricingType.payAtVenue) return null;
                      final parsed = num.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid ticket price greater than 0';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Save Changes' : 'Publish Event'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerPickerCard extends StatelessWidget {
  const _BannerPickerCard({
    required this.pickedBanner,
    required this.existingBannerUrl,
    required this.onPick,
    required this.onRemove,
  });

  final File? pickedBanner;
  final String existingBannerUrl;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget preview;
    if (pickedBanner != null) {
      preview = Image.file(
        pickedBanner!,
        height: 170,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    } else if (existingBannerUrl.isNotEmpty) {
      preview = CachedNetworkImage(
        imageUrl: existingBannerUrl,
        height: 170,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          height: 170,
          color: theme.colorScheme.surfaceContainerHighest,
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (_, _, _) => Container(
          height: 170,
          color: theme.colorScheme.surfaceContainerHighest,
          child: const Center(
            child: Icon(Icons.broken_image_outlined, size: 40),
          ),
        ),
      );
    } else {
      preview = Container(
        height: 170,
        width: double.infinity,
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 40,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 8),
            const Text('Tap to upload event banner (JPG/PNG, max 5 MB)'),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPick,
        child: Stack(
          children: [
            preview,
            if (onRemove != null)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
