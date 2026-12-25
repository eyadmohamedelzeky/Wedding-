import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api_exception.dart';
import '../../data/models/session.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.error,
    this.submitting = false,
  });

  final AuthStatus status;
  final Session? session;
  final ApiException? error;
  final bool submitting;

  User? get user => session?.user;
  List<Membership> get memberships => session?.memberships ?? const [];
  bool get isPlatformAdmin => session?.user.isPlatformAdmin ?? false;

  AuthState copyWith({
    AuthStatus? status,
    Session? session,
    ApiException? error,
    bool? submitting,
    bool clearError = false,
  }) =>
      AuthState(
        status: status ?? this.status,
        session: session ?? this.session,
        error: clearError ? null : (error ?? this.error),
        submitting: submitting ?? this.submitting,
      );

  @override
  List<Object?> get props => [status, session, error, submitting];
}

/// Owns the session: restore it, sign in, sign out, and react to a 401.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required this.repository}) : super(const AuthState());

  final AuthRepository repository;

  /// Called once at startup: a saved token means the app opens signed in.
  Future<void> restore() async {
    emit(state.copyWith(status: AuthStatus.unknown));
    try {
      final session = await repository.restore();
      if (session == null) {
        emit(const AuthState(status: AuthStatus.signedOut));
        return;
      }
      emit(AuthState(status: AuthStatus.signedIn, session: session));
    } on ApiException {
      // A rejected or expired token is not an error worth showing: the person
      // lands on the login screen and can sign in again.
      emit(const AuthState(status: AuthStatus.signedOut));
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    emit(state.copyWith(submitting: true, clearError: true));
    try {
      final session = await repository.login(email: email.trim(), password: password);
      emit(AuthState(status: AuthStatus.signedIn, session: session));
    } on ApiException catch (error) {
      emit(state.copyWith(submitting: false, status: AuthStatus.signedOut, error: error));
    }
  }

  Future<void> signOut() async {
    await repository.logout();
    emit(const AuthState(status: AuthStatus.signedOut));
  }

  /// The API client calls this when any request comes back 401.
  void onUnauthenticated() {
    if (state.status == AuthStatus.signedIn) {
      emit(const AuthState(status: AuthStatus.signedOut));
    }
  }
}
