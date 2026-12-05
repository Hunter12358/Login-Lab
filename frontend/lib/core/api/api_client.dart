import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/api_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class TokenStore {
  String? value;
  void clear() => value = null;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    Uri? baseUri,
    TokenStore? tokenStore,
    this._onUnauthorized,
  }) : _client = client ?? http.Client(),
       tokenStore = tokenStore ?? TokenStore() {
    final configured =
        baseUri ??
        Uri.parse(
          const String.fromEnvironment(
            'LOGINLAB_API_BASE_URL',
            defaultValue: 'http://localhost:3000/api',
          ),
        );
    this.baseUri = configured.path.endsWith('/')
        ? configured
        : configured.replace(path: '${configured.path}/');
  }
  final http.Client _client;
  late final Uri baseUri;
  final TokenStore tokenStore;
  final void Function()? _onUnauthorized;
  Future<Json> _request(
    String method,
    String path, {
    Json? body,
    Map<String, String>? query,
  }) async {
    final uri = baseUri.resolve(path).replace(queryParameters: query);
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (tokenStore.value != null) {
      headers['Authorization'] = 'Bearer ${tokenStore.value}';
    }
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    late final http.Response response;
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 12));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
        'The API did not respond in time. Check that the backend is running.',
        null,
      );
    } on http.ClientException {
      throw const ApiException(
        'Cannot reach the LoginLab API. Start the backend and try again.',
        null,
      );
    }
    late final Json data;
    try {
      if (response.body.isEmpty) {
        data = <String, dynamic>{};
      } else {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          throw ApiException(
            'The API returned an unexpected response body.',
            response.statusCode,
          );
        }
        data = decoded;
      }
    } on FormatException {
      throw ApiException('The API returned invalid JSON.', response.statusCode);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && tokenStore.value != null) {
        tokenStore.clear();
        _onUnauthorized?.call();
      }
      final message = data['message'];
      throw ApiException(
        message is List ? message.join(', ') : '$message',
        response.statusCode,
      );
    }
    return data;
  }

  Future<LoginResult> login(String username, String password) async =>
      LoginResult.fromJson(
        await _request(
          'POST',
          'auth/login',
          body: {'username': username, 'password': password},
        ),
      );
  Future<UserProfile> me() async =>
      UserProfile.fromJson(await _request('GET', 'auth/me'));
  Future<DashboardSummary> dashboard() async =>
      DashboardSummary.fromJson(await _request('GET', 'dashboard/summary'));
  Future<SecuritySettings> settings() async =>
      SecuritySettings.fromJson(await _request('GET', 'settings'));
  Future<SecuritySettings> saveSettings(SecuritySettings settings) async =>
      SecuritySettings.fromJson(
        await _request('PATCH', 'settings', body: settings.toJson()),
      );
  Future<SimulationComparison> compare(String scenario) async =>
      SimulationComparison.fromJson(
        await _request(
          'POST',
          'lab/simulations/compare',
          body: {'scenario': scenario},
        ),
      );
  Future<HistoryPage> history(int page) async => HistoryPage.fromJson(
    await _request(
      'GET',
      'lab/simulations',
      query: {'page': '$page', 'limit': '10'},
    ),
  );
  Future<SimulationComparison> simulation(String id) async =>
      SimulationComparison.fromJson(
        await _request('GET', 'lab/simulations/$id'),
      );
  Future<EventPage> events({
    required int page,
    String? eventType,
    String? outcome,
    bool? simulation,
  }) async {
    final q = <String, String>{'page': '$page', 'limit': '20'};
    if (eventType != null) q['eventType'] = eventType;
    if (outcome != null) q['outcome'] = outcome;
    if (simulation != null) q['isSimulation'] = '$simulation';
    return EventPage.fromJson(await _request('GET', 'events', query: q));
  }
}
