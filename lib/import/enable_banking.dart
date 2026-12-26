import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../budget/stored_names.dart';
import 'bank_api.dart';
import 'bank_sync.dart';
import 'rsa.dart';
import 'statement.dart';

/// What a request answered: its HTTP status and body.
typedef HttpAnswer = ({int status, String body});

/// Sends one request. [body] is JSON, for `POST` only.
typedef HttpSend = Future<HttpAnswer> Function(
  String method,
  Uri uri, {
  required Map<String, String> headers,
  String? body,
});

Future<HttpAnswer> httpSend(
  String method,
  Uri uri, {
  required Map<String, String> headers,
  String? body,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.openUrl(method, uri);
    headers.forEach(request.headers.set);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(body);
    }
    final response = await request.close().timeout(const Duration(seconds: 60));
    final text = await response.transform(utf8.decoder).join();
    return (status: response.statusCode, body: text);
  } finally {
    client.close(force: true);
  }
}

const enableBankingApi = 'https://api.enablebanking.com';

/// What signs the requests to Enable Banking: the application's id, its
/// private key, and the address banks send the user back to.
class EnableBankingApp {
  const EnableBankingApp({
    required this.id,
    required this.key,
    required this.redirectUrl,
  });

  final String id;
  final RsaPrivateKey key;
  final String redirectUrl;
}

/// The Enable Banking API, as https://enablebanking.com/docs/api/reference/
/// describes it.
class EnableBankingApi implements BankApi {
  EnableBankingApi(this._app, this._send, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final EnableBankingApp _app;
  final HttpSend _send;
  final DateTime Function() _now;

  /// Tokens may last up to a day; an hour is what the quick start signs.
  static const _lifetime = 3600;

  String _token() {
    final iat = _now().millisecondsSinceEpoch ~/ 1000;
    return signJwt(
      _app.key,
      header: {'typ': 'JWT', 'alg': 'RS256', 'kid': _app.id},
      claims: {
        'iss': 'enablebanking.com',
        'aud': 'api.enablebanking.com',
        'iat': iat,
        'exp': iat + _lifetime,
      },
    );
  }

  Future<Map<String, Object?>> _call(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, Object?>? body,
  }) async {
    final uri = Uri.parse('$enableBankingApi$path')
        .replace(queryParameters: query);
    final HttpAnswer answer;
    try {
      answer = await _send(
        method,
        uri,
        headers: {
          HttpHeaders.authorizationHeader: 'Bearer ${_token()}',
          HttpHeaders.acceptHeader: 'application/json',
        },
        body: body == null ? null : jsonEncode(body),
      );
    } on SocketException {
      throw const BankApiException(BankProblem.unreachable);
    } on HttpException {
      throw const BankApiException(BankProblem.unreachable);
    } on TimeoutException {
      throw const BankApiException(BankProblem.unreachable);
    }
    Object? json;
    try {
      json = answer.body.isEmpty ? null : jsonDecode(answer.body);
    } on FormatException {
      json = null;
    }
    final message = json is Map ? json['message'] as String? : null;
    switch (answer.status) {
      case 401 || 403:
        throw BankApiException(BankProblem.refused, message);
      case 429:
        throw BankApiException(BankProblem.tooMany, message);
      case 400 || 404 || 422:
        throw BankApiException(BankProblem.rejected, message);
      case < 200 || >= 300:
        throw BankApiException(BankProblem.unreachable, message);
    }
    if (json is! Map<String, Object?>) {
      throw const BankApiException(BankProblem.unreachable);
    }
    return json;
  }

  /// Runs [read] on an answer, taking a shape other than the documented one
  /// for no answer at all.
  T _read<T>(T Function() read) {
    try {
      return read();
    } on TypeError {
      throw const BankApiException(BankProblem.unreachable);
    } on FormatException {
      throw const BankApiException(BankProblem.unreachable);
    }
  }

  @override
  Future<BankApplication> application() async {
    final json = await _call('GET', '/application');
    return _read(
      () => BankApplication(
        name: json['name'] as String? ?? '',
        environment: switch (json['environment']) {
          'PRODUCTION' => BankEnvironment.production,
          'SANDBOX' => BankEnvironment.sandbox,
          _ => null,
        },
        redirectUrls: [
          for (final u in json['redirect_urls'] as List? ?? const [])
            u as String,
        ],
        active: json['active'] as bool? ?? false,
      ),
    );
  }

  @override
  Future<List<BankInfo>> banks(String country) async {
    final json = await _call(
      'GET',
      '/aspsps',
      query: {'country': country, 'psu_type': 'personal', 'service': 'AIS'},
    );
    return _read(
      () => [
        for (final a in json['aspsps'] as List)
          BankInfo(
            name: (a as Map)['name'] as String,
            country: a['country'] as String,
            maxConsentDays: switch (a['maximum_consent_validity']) {
              final int seconds => seconds ~/ Duration.secondsPerDay,
              _ => null,
            },
          ),
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    );
  }

  @override
  Future<Uri> authorize({
    required BankInfo bank,
    required DateTime validUntil,
    required String state,
    required String redirectUrl,
  }) async {
    final json = await _call(
      'POST',
      '/auth',
      body: {
        'access': {'valid_until': validUntil.toUtc().toIso8601String()},
        'aspsp': {'name': bank.name, 'country': bank.country},
        'state': state,
        'redirect_url': redirectUrl,
        'psu_type': 'personal',
        'language': 'fr',
      },
    );
    return _read(() => Uri.parse(json['url'] as String));
  }

  @override
  Future<BankSession> openSession(String code) async {
    final json = await _call('POST', '/sessions', body: {'code': code});
    return _read(
      () => BankSession(
        id: json['session_id'] as String,
        validUntil: DateTime.parse(
          (json['access'] as Map)['valid_until'] as String,
        ),
        accounts: [
          for (final a in json['accounts'] as List)
            if ((a as Map)['uid'] case final String uid) _account(uid, a),
        ],
      ),
    );
  }

  @override
  Future<BankSession?> session(String sessionId) async {
    final Map<String, Object?> json;
    try {
      json = await _call('GET', '/sessions/${Uri.encodeComponent(sessionId)}');
    } on BankApiException catch (e) {
      if (e.problem == BankProblem.rejected) return null;
      rethrow;
    }
    if (json['status'] != 'AUTHORIZED') return null;
    final (validUntil, uids) = _read(
      () => (
        DateTime.parse((json['access'] as Map)['valid_until'] as String),
        [for (final uid in json['accounts'] as List) uid as String],
      ),
    );
    final accounts = <RemoteAccount>[];
    for (final uid in uids) {
      final details = await _call(
        'GET',
        '/accounts/${Uri.encodeComponent(uid)}/details',
      );
      accounts.add(_read(() => _account(uid, details)));
    }
    return BankSession(
      id: sessionId,
      validUntil: validUntil,
      accounts: accounts,
    );
  }

  static RemoteAccount _account(String uid, Map a) => RemoteAccount(
    uid: uid,
    hash: a['identification_hash'] as String,
    name: _accountName(a),
    type: a['cash_account_type'] as String? ?? 'OTHR',
    iban: (a['account_id'] as Map?)?['iban'] as String?,
    currency: a['currency'] as String?,
  );

  /// What Banque Populaire puts in `details`, alike for every account:
  /// `features:IP,SCT`, which looks like the payments it allows.
  static final _features = RegExp('^features:', caseSensitive: false);

  /// What the bank calls the account. Not its `name`, which is that of its
  /// holder: every account of the user would be called the same.
  static String _accountName(Map a) =>
      [a['details'], a['product']]
          .whereType<String>()
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty && !_features.hasMatch(name))
          .firstOrNull ??
      accountTypeLabel(
        accountTypeOfBank(a['cash_account_type'] as String? ?? 'OTHR').$1,
      );

  /// Booked balances first: the transactions brought in are booked ones.
  static const _balanceOrder = [
    'CLBD',
    'ITBD',
    'OPBD',
    'XPCD',
    'CLAV',
    'ITAV',
    'OPAV',
    'FWAV',
    'VALU',
    'PRCD',
    'INFO',
    'OTHR',
  ];

  @override
  Future<int?> balance(String accountUid) async {
    final json = await _call(
      'GET',
      '/accounts/${Uri.encodeComponent(accountUid)}/balances',
    );
    return _read(() {
      final balances = [
        for (final b in json['balances'] as List? ?? const []) b as Map,
      ];
      int rank(Map b) {
        final i = _balanceOrder.indexOf(b['balance_type'] as String? ?? '');
        return i < 0 ? _balanceOrder.length : i;
      }

      balances.sort((a, b) => rank(a).compareTo(rank(b)));
      final first = balances.firstOrNull;
      if (first == null) return null;
      final amount = (first['balance_amount'] as Map)['amount'] as String;
      return parseStatementAmount(amount, decimalComma: false);
    });
  }

  /// Guards against an answer that would page forever.
  static const _maxPages = 100;

  @override
  Future<List<StatementLine>> transactions(
    String accountUid, {
    required String from,
  }) async {
    try {
      return await _transactions(accountUid, from);
    } on BankApiException catch (e) {
      if (e.problem != BankProblem.rejected) rethrow;
      // Many banks turn down a period that starts more than 90 days ago, or
      // before the account was opened. This strategy gives what they have of
      // it, but may take more of the calls they allow.
      final lines = await _transactions(accountUid, from, longest: true);
      return [
        for (final l in lines)
          if (l.date == null || l.date!.compareTo(from) >= 0) l,
      ];
    }
  }

  @override
  Future<List<StatementLine>> history(String accountUid) =>
      _transactions(accountUid, null, longest: true);

  Future<List<StatementLine>> _transactions(
    String accountUid,
    String? from, {
    bool longest = false,
  }) async {
    final lines = <StatementLine>[];
    String? next;
    for (var page = 0; page < _maxPages; page++) {
      final json = await _call(
        'GET',
        '/accounts/${Uri.encodeComponent(accountUid)}/transactions',
        query: {
          'date_from': ?from,
          if (longest) 'strategy': 'longest',
          'continuation_key': ?next,
        },
      );
      _read(() {
        for (final t in json['transactions'] as List? ?? const []) {
          if (enableBankingLine(t as Map) case final line?) lines.add(line);
        }
      });
      next = json['continuation_key'] as String?;
      if (next == null || next.isEmpty) return lines;
    }
    // Cut short, it would pass for all there is.
    throw const BankApiException(BankProblem.unreachable);
  }

  @override
  Future<void> closeSession(String sessionId) async {
    await _call('DELETE', '/sessions/${Uri.encodeComponent(sessionId)}');
  }
}

final _isoDay = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// The statement line of a booked Enable Banking transaction; null for one
/// that is pending, cancelled or otherwise not booked yet.
StatementLine? enableBankingLine(Map t) {
  if (t['status'] != 'BOOK') return null;
  final debit = t['credit_debit_indicator'] == 'DBIT';
  final date = [
    t['booking_date'],
    t['value_date'],
    t['transaction_date'],
  ].whereType<String>().where(_isoDay.hasMatch).firstOrNull;
  final remittance = [
    for (final r in t['remittance_information'] as List? ?? const [])
      if (r is String && r.trim().isNotEmpty) r.trim(),
  ].join(' ');
  final party = (t[debit ? 'creditor' : 'debtor'] as Map?)?['name'];
  final label = remittance.isNotEmpty
      ? remittance
      : party is String && party.trim().isNotEmpty
      ? party.trim()
      : (t['note'] as String? ?? '').trim();
  return bankLine(
    date: date,
    amount: (t['transaction_amount'] as Map)['amount'] as String,
    debit: debit,
    label: label,
    reference: switch (t['entry_reference']) {
      final String reference => reference.trim(),
      _ => null,
    },
  );
}
