import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main()',
  );
});

final localPrefsServiceProvider = Provider<LocalPrefsService>((ref) {
  return LocalPrefsService(ref.watch(sharedPreferencesProvider));
});

class LocalPrefsService {
  LocalPrefsService(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'mehfil_has_seen_onboarding';
  static const _ticketsCachePrefix = 'mehfil_cached_tickets_';

  bool hasSeenOnboarding() => _prefs.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingKey, true);

  String? getCachedTicketsJson(String userId) {
    if (userId.isEmpty) return null;
    return _prefs.getString('$_ticketsCachePrefix$userId');
  }

  Future<void> saveCachedTicketsJson(String userId, String jsonString) {
    if (userId.isEmpty) return Future.value();
    return _prefs.setString('$_ticketsCachePrefix$userId', jsonString);
  }
}
