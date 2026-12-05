import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../api/api_client.dart';
import '../models/api_models.dart';

final tokenStoreProvider = Provider((ref) => TokenStore());
final httpClientProvider = Provider((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final apiClientProvider = Provider(
  (ref) => ApiClient(
    client: ref.watch(httpClientProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    onUnauthorized: () => ref.read(authProvider.notifier).logout(),
  ),
);

class AuthState {
  const AuthState({this.user, this.busy = false, this.error});
  final UserProfile? user;
  final bool busy;
  final String? error;
  bool get authenticated => user != null;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();
  Future<bool> login(String username, String password) async {
    ref.read(tokenStoreProvider).clear();
    state = const AuthState(busy: true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .login(username.trim(), password);
      ref.read(tokenStoreProvider).value = result.accessToken;
      state = AuthState(user: result.user);
      return true;
    } on ApiException catch (e) {
      state = AuthState(
        error: e.statusCode == 401
            ? 'Username or password is incorrect.'
            : e.message,
      );
      return false;
    }
  }

  void logout() {
    ref.read(tokenStoreProvider).clear();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
final dashboardProvider = FutureProvider(
  (ref) => ref.watch(apiClientProvider).dashboard(),
);
final settingsProvider = FutureProvider(
  (ref) => ref.watch(apiClientProvider).settings(),
);
final historyProvider = FutureProvider.family(
  (ref, int page) => ref.watch(apiClientProvider).history(page),
);
final simulationProvider = FutureProvider.family(
  (ref, String id) => ref.watch(apiClientProvider).simulation(id),
);

class EventQuery {
  const EventQuery(this.page, this.eventType, this.outcome, this.simulation);
  final int page;
  final String? eventType, outcome;
  final bool? simulation;
  @override
  bool operator ==(Object other) =>
      other is EventQuery &&
      page == other.page &&
      eventType == other.eventType &&
      outcome == other.outcome &&
      simulation == other.simulation;
  @override
  int get hashCode => Object.hash(page, eventType, outcome, simulation);
}

final eventsProvider = FutureProvider.family(
  (ref, EventQuery q) => ref
      .watch(apiClientProvider)
      .events(
        page: q.page,
        eventType: q.eventType,
        outcome: q.outcome,
        simulation: q.simulation,
      ),
);
