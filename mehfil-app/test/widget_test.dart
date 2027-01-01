// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mehfil_app/app.dart';
import 'package:mehfil_app/core/config/env.dart';
import 'package:mehfil_app/core/storage/local_prefs_service.dart';
import 'package:mehfil_app/core/storage/secure_storage_service.dart';
import 'package:mehfil_app/features/auth/presentation/login_screen.dart';
import 'package:mehfil_app/features/events/domain/event_detail_model.dart';
import 'package:mehfil_app/features/events/domain/event_model.dart';
import 'package:mehfil_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mehfil_app/features/organizer/domain/check_in_models.dart';
import 'package:mehfil_app/features/tickets/domain/ticket_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSecureStorageService extends SecureStorageService {
  String? _access;
  String? _refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async => _access;

  @override
  Future<String?> getRefreshToken() async => _refresh;

  @override
  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
  }
}

void main() {
  testWidgets('First launch routes from Splash to Onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          secureStorageServiceProvider.overrideWithValue(
            _FakeSecureStorageService(),
          ),
        ],
        child: const MehfilApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('Returning unauthenticated user routes to Login', (tester) async {
    SharedPreferences.setMockInitialValues({
      'mehfil_has_seen_onboarding': true,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          secureStorageServiceProvider.overrideWithValue(
            _FakeSecureStorageService(),
          ),
        ],
        child: const MehfilApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  group('Phase 2 models & media URL', () {
    test('Env.resolveMediaUrl resolves relative and absolute paths', () {
      expect(Env.resolveMediaUrl(''), '');
      expect(
        Env.resolveMediaUrl('https://cdn.example.com/banner.png'),
        'https://cdn.example.com/banner.png',
      );
      expect(
        Env.resolveMediaUrl('/uploads/events/test.jpg'),
        'http://10.0.2.2:5000/uploads/events/test.jpg',
      );
      expect(
        Env.resolveMediaUrl('uploads/events/test.jpg'),
        'http://10.0.2.2:5000/uploads/events/test.jpg',
      );
    });

    test('EventModel.fromJson parses event, organizer, pricing & seats', () {
      final event = EventModel.fromJson({
        'id': 'evt_1',
        'title': 'Flutter Meetup Lahore',
        'description': 'A community meetup on Flutter and Riverpod.',
        'category': 'tech',
        'mode': 'in_person',
        'city': 'Lahore',
        'venue': 'Arfa Tower',
        'meetingLink': '',
        'startDate': '2026-12-30T13:00:00.000Z',
        'endDate': '2026-12-30T15:00:00.000Z',
        'capacity': 100,
        'bookedSeats': 25,
        'pricingType': 'pay_at_venue',
        'price': 500,
        'currency': 'PKR',
        'bannerUrl': '/uploads/events/banner.png',
        'status': 'published',
        'organizer': {
          'id': 'org_1',
          'name': 'Ali',
          'organizationName': 'GDG Lahore',
          'city': 'Lahore',
        },
      });

      expect(event.id, 'evt_1');
      expect(event.category, EventCategory.tech);
      expect(event.mode, EventMode.inPerson);
      expect(event.remainingSeats, 75);
      expect(event.isFree, isFalse);
      expect(event.priceLabel, 'Pay at Venue • PKR 500');
      expect(event.locationLabel, 'Arfa Tower, Lahore');
      expect(event.organizer.displayName, 'GDG Lahore');
    });
  });

  group('Phase 3 discovery & profile models', () {
    final sampleEventJson = {
      'id': 'evt_2',
      'title': 'Global Open-Source Sprint',
      'description': 'Remote weekend sprint for Flutter & Node.js.',
      'category': 'tech',
      'mode': 'online',
      'city': 'Online',
      'venue': '',
      'meetingLink': '',
      'startDate': '2027-01-10T10:00:00.000Z',
      'endDate': '2027-01-10T14:00:00.000Z',
      'capacity': 500,
      'bookedSeats': 76,
      'pricingType': 'free',
      'price': 0,
      'currency': 'USD',
      'bannerUrl': '',
      'status': 'published',
      'organizer': {
        'id': 'org_2',
        'name': 'Omar Farooq',
        'organizationName': 'OpenSource Global',
        'city': 'London',
      },
    };

    test('PaginatedEventsResult.fromJson parses events, meta & cities', () {
      final result = PaginatedEventsResult.fromJson({
        'events': [sampleEventJson],
        'pagination': {
          'page': 1,
          'limit': 4,
          'total': 9,
          'totalPages': 3,
          'hasMore': true,
        },
        'availableCities': ['Dubai', 'Islamabad', 'Karachi', 'Lahore'],
      });

      expect(result.events, hasLength(1));
      expect(result.events.first.title, 'Global Open-Source Sprint');
      expect(result.pagination.page, 1);
      expect(result.pagination.limit, 4);
      expect(result.pagination.total, 9);
      expect(result.pagination.totalPages, 3);
      expect(result.pagination.hasMore, isTrue);
      expect(result.availableCities, ['Dubai', 'Islamabad', 'Karachi', 'Lahore']);
    });

    test('EventDetailResult.fromJson parses event, follow & booking flags', () {
      final detail = EventDetailResult.fromJson({
        'event': sampleEventJson,
        'isFollowed': true,
        'followerCount': 14,
        'hasBooked': false,
      });

      expect(detail.event.id, 'evt_2');
      expect(detail.isFollowed, isTrue);
      expect(detail.followerCount, 14);
      expect(detail.hasBooked, isFalse);

      final toggled = detail.copyWith(isFollowed: false, followerCount: 13);
      expect(toggled.isFollowed, isFalse);
      expect(toggled.followerCount, 13);
    });

    test('OrganizerPublicProfile.fromJson parses organizer, counts & events', () {
      final profile = OrganizerPublicProfile.fromJson({
        'organizer': {
          'id': 'org_2',
          'name': 'Omar Farooq',
          'organizationName': 'OpenSource Global',
          'city': 'London',
        },
        'followerCount': 22,
        'isFollowed': true,
        'upcomingEvents': [sampleEventJson],
      });

      expect(profile.organizer.displayName, 'OpenSource Global');
      expect(profile.organizer.city, 'London');
      expect(profile.followerCount, 22);
      expect(profile.isFollowed, isTrue);
      expect(profile.upcomingEvents, hasLength(1));
      expect(profile.upcomingEvents.first.id, 'evt_2');
    });
  });

  group('Phase 4 ticket serialization', () {
    test('TicketModel.fromJson and toJson round-trip free & paid tickets', () {
      final paidJson = {
        'id': 'tkt_1',
        'ticketCode': 'MEH-AB12CD34',
        'qrToken': 'token_hex_abc',
        'status': 'valid',
        'paymentMethod': 'pay_at_venue',
        'paymentStatus': 'pending',
        'amountDue': 500,
        'amountPaid': 0,
        'currency': 'PKR',
        'checkedInAt': null,
        'cancelledAt': null,
        'createdAt': '2026-12-30T10:00:00.000Z',
        'event': {
          'id': 'evt_10',
          'title': 'CodeFest 2027',
          'category': 'university',
          'mode': 'in_person',
          'city': 'Lahore',
          'venue': 'FAST NUCES',
          'meetingLink': '',
          'startDate': '2027-01-15T09:00:00.000Z',
          'endDate': '2027-01-15T18:00:00.000Z',
          'bannerUrl': '/uploads/events/test.png',
          'status': 'published',
          'organizer': {
            'id': 'org_1',
            'name': 'Hamza',
            'organizationName': 'GDG Lahore',
            'city': 'Lahore',
          },
        },
        'attendee': {
          'id': 'att_1',
          'name': 'Ayesha',
          'email': 'attendee@mehfil.dev',
          'city': 'Lahore',
        },
      };

      final parsed = TicketModel.fromJson(paidJson);
      expect(parsed.id, 'tkt_1');
      expect(parsed.ticketCode, 'MEH-AB12CD34');
      expect(parsed.isValid, isTrue);
      expect(parsed.paymentDisplayLabel, 'PKR 500 • Pay at Venue');
      expect(parsed.event.organizerName, 'GDG Lahore');
      expect(parsed.attendeeName, 'Ayesha');
      expect(parsed.attendeeCity, 'Lahore');

      final roundTripped = TicketModel.fromJson(parsed.toJson());
      expect(roundTripped.id, parsed.id);
      expect(roundTripped.ticketCode, parsed.ticketCode);
      expect(roundTripped.qrToken, parsed.qrToken);
      expect(roundTripped.status, parsed.status);
      expect(roundTripped.paymentMethod, parsed.paymentMethod);
      expect(roundTripped.paymentStatus, parsed.paymentStatus);
      expect(roundTripped.amountDue, parsed.amountDue);
      expect(roundTripped.currency, parsed.currency);
      expect(roundTripped.event.id, parsed.event.id);
      expect(roundTripped.event.organizerName, parsed.event.organizerName);
      expect(roundTripped.attendeeName, parsed.attendeeName);
      expect(roundTripped.attendeeEmail, parsed.attendeeEmail);
      expect(roundTripped.attendeeCity, parsed.attendeeCity);
      expect(roundTripped.createdAt.toUtc(), parsed.createdAt.toUtc());
    });
  });

  group('Phase 5 gate check-in & attendees models', () {
    Map<String, dynamic> buildTicketJson({
      String status = 'valid',
      String paymentStatus = 'pending',
      num amountPaid = 0,
      String? checkedInAt,
    }) => {
      'id': 'tkt_5',
      'ticketCode': 'MEH-55AA11BB',
      'qrToken': 'qr_token_55aa11bb',
      'status': status,
      'paymentMethod': 'pay_at_venue',
      'paymentStatus': paymentStatus,
      'amountDue': 500,
      'amountPaid': amountPaid,
      'currency': 'PKR',
      'checkedInAt': checkedInAt,
      'cancelledAt': null,
      'createdAt': '2027-01-01T10:00:00.000Z',
      'event': {
        'id': 'evt_5',
        'title': 'Mehfil Gate Summit',
        'category': 'tech',
        'mode': 'in_person',
        'city': 'Lahore',
        'venue': 'Arfa Tower',
        'meetingLink': '',
        'startDate': '2027-02-01T10:00:00.000Z',
        'endDate': '2027-02-01T13:00:00.000Z',
        'bannerUrl': '',
        'status': 'published',
        'organizer': {
          'id': 'org_5',
          'name': 'Hamza',
          'organizationName': 'GDG Lahore',
          'city': 'Lahore',
        },
      },
      'attendee': {
        'id': 'att_5',
        'name': 'Bilal',
        'email': 'bilal@example.com',
        'city': 'Lahore',
      },
    };

    test('CheckInResult.fromJson parses paymentPending and checkedIn states', () {
      final pending = CheckInResult.fromJson({
        'paymentPending': true,
        'checkedIn': false,
        'ticket': buildTicketJson(),
      });

      expect(pending.paymentPending, isTrue);
      expect(pending.checkedIn, isFalse);
      expect(pending.ticket.isValid, isTrue);
      expect(pending.ticket.paymentStatus, PaymentStatus.pending);

      final confirmed = CheckInResult.fromJson({
        'paymentPending': false,
        'checkedIn': true,
        'ticket': buildTicketJson(
          status: 'checked_in',
          paymentStatus: 'paid',
          amountPaid: 500,
          checkedInAt: '2027-02-01T10:15:00.000Z',
        ),
      });

      expect(confirmed.paymentPending, isFalse);
      expect(confirmed.checkedIn, isTrue);
      expect(confirmed.ticket.isCheckedIn, isTrue);
      expect(confirmed.ticket.paymentStatus, PaymentStatus.paid);
      expect(confirmed.ticket.amountPaid, 500);
      expect(confirmed.ticket.checkedInAt, isNotNull);
    });

    test('EventAttendeesResult.fromJson parses attendee list and stats', () {
      final result = EventAttendeesResult.fromJson({
        'attendees': [
          buildTicketJson(
            status: 'checked_in',
            paymentStatus: 'paid',
            amountPaid: 500,
            checkedInAt: '2027-02-01T10:15:00.000Z',
          ),
        ],
        'stats': {
          'checkedInCount': 1,
          'bookedSeats': 10,
          'capacity': 50,
          'validCount': 9,
          'cancelledCount': 0,
          'pendingPaymentCount': 4,
          'totalCollected': 500,
          'currency': 'PKR',
        },
      });

      expect(result.attendees, hasLength(1));
      expect(result.attendees.first.attendeeName, 'Bilal');
      expect(result.stats.checkedInCount, 1);
      expect(result.stats.bookedSeats, 10);
      expect(result.stats.capacity, 50);
      expect(result.stats.validCount, 9);
      expect(result.stats.pendingPaymentCount, 4);
      expect(result.stats.totalCollected, 500);
      expect(result.stats.currency, 'PKR');
    });
  });
}
