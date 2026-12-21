import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/local_prefs_service.dart';
import '../../data/auth_repository.dart';
import '../../domain/user_model.dart';

enum AuthStatus { initial, unauthenticated, authenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.hasSeenOnboarding = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final UserModel? user;
  final bool hasSeenOnboarding;
  final bool isSubmitting;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? hasSeenOnboarding,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  bool _initialized = false;

  @override
  AuthState build() {
    final prefs = ref.watch(localPrefsServiceProvider);
    return AuthState(
      status: AuthStatus.initial,
      hasSeenOnboarding: prefs.hasSeenOnboarding(),
    );
  }

  Future<void> initializeApp() async {
    if (_initialized) return;
    _initialized = true;

    final repo = ref.read(authRepositoryProvider);
    final prefs = ref.read(localPrefsServiceProvider);
    final seenOnboarding = prefs.hasSeenOnboarding();

    final hasSession = await repo.hasStoredSession();
    if (!hasSession) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        hasSeenOnboarding: seenOnboarding,
        clearUser: true,
      );
      return;
    }

    try {
      // Triggers automatic silent refresh via Dio interceptor if access token expired
      final user = await repo.getMe();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        hasSeenOnboarding: seenOnboarding,
        clearError: true,
      );
    } catch (_) {
      await repo.clearLocalSession();
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        hasSeenOnboarding: seenOnboarding,
        clearUser: true,
      );
    }
  }

  Future<void> completeOnboarding() async {
    await ref.read(localPrefsServiceProvider).setOnboardingSeen();
    state = state.copyWith(hasSeenOnboarding: true);
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String organizationName = '',
    String city = '',
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await ref
          .read(authRepositoryProvider)
          .register(
            name: name,
            email: email,
            password: password,
            role: role,
            organizationName: organizationName,
            city: city,
          );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      clearUser: true,
      clearError: true,
    );
  }

  void forceLogout() {
    state = state.copyWith(status: AuthStatus.unauthenticated, clearUser: true);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}
