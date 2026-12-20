import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/month.dart';
import 'ynab.dart';

/// What a request to YNAB answered: its HTTP status and body.
typedef YnabResponse = ({int status, String body});

/// Sends `GET` [uri] with [token] as a bearer token.
typedef YnabFetch = Future<YnabResponse> Function(Uri uri, String token);

/// Why YNAB could not be read.
enum YnabApiProblem {
  /// The token was refused (401, 403).
  token,

  /// The token is used for more than 200 requests an hour (429).
  tooMany,

  /// The plan is gone (404).
  notFound,

  /// No answer, or one that is not what the documentation describes.
  unreachable,
}

class YnabApiException implements Exception {
  const YnabApiException(this.problem);

  final YnabApiProblem problem;

  @override
  String toString() => 'YnabApiException($problem)';
}

const ynabApiBase = 'https://api.ynab.com/v1';

Future<YnabResponse> ynabHttpGet(Uri uri, String token) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(uri);
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
      ..set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 60));
    final body = await response.transform(utf8.decoder).join();
    return (status: response.statusCode, body: body);
  } finally {
    client.close(force: true);
  }
}

/// Reads plans with a personal access token. The token is only held here,
/// for the requests it signs.
class YnabApi {
  const YnabApi(this._fetch, this._token);

  final YnabFetch _fetch;
  final String _token;

  Future<Map<String, Object?>> _get(String path) async {
    final YnabResponse response;
    try {
      response = await _fetch(Uri.parse('$ynabApiBase$path'), _token.trim());
    } on SocketException {
      throw const YnabApiException(YnabApiProblem.unreachable);
    } on HttpException {
      throw const YnabApiException(YnabApiProblem.unreachable);
    } on TimeoutException {
      throw const YnabApiException(YnabApiProblem.unreachable);
    }
    switch (response.status) {
      case 401 || 403:
        throw const YnabApiException(YnabApiProblem.token);
      case 404:
        throw const YnabApiException(YnabApiProblem.notFound);
      case 429:
        throw const YnabApiException(YnabApiProblem.tooMany);
      case < 200 || >= 300:
        throw const YnabApiException(YnabApiProblem.unreachable);
    }
    try {
      return jsonDecode(response.body) as Map<String, Object?>;
    } on FormatException {
      throw const YnabApiException(YnabApiProblem.unreachable);
    } on TypeError {
      throw const YnabApiException(YnabApiProblem.unreachable);
    }
  }

  /// The plans of the account, most recently changed first.
  Future<List<YnabPlanSummary>> plans() async {
    final json = await _get('/plans');
    final List<YnabPlanSummary> plans;
    try {
      plans = ynabPlansFromApi(json);
    } on TypeError {
      throw const YnabApiException(YnabApiProblem.unreachable);
    }
    return plans
      ..sort((a, b) => (b.modified ?? '').compareTo(a.modified ?? ''));
  }

  /// The whole of plan [id], in one request.
  Future<YnabPlan> plan(String id, {required Month current}) async {
    final json = await _get('/plans/${Uri.encodeComponent(id)}');
    final plan = (json['data'] as Map?)?['plan'];
    if (plan is! Map<String, Object?>) {
      throw const YnabApiException(YnabApiProblem.unreachable);
    }
    try {
      return ynabPlanFromApi(plan, current: current);
    } on TypeError {
      throw const YnabApiException(YnabApiProblem.unreachable);
    }
  }
}
