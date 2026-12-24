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
import 'package:mehfil_app/features/events/domain/event_model.dart';
import 'package:mehfil_app/features/onboarding/presentation/onboarding_screen.dart';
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
}
