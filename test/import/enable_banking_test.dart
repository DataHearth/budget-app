import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/enable_banking.dart';
import 'package:pecule/import/rsa.dart';
import 'package:pecule/import/statement.dart';

typedef _Request = ({
  String method,
  Uri uri,
  Map<String, String> headers,
  String? body,
});

/// Answers the requests of a test from [answers], by `METHOD /path`, in
/// order when a path has several, and records them.
class _Server {
  _Server(this.answers);

  final Map<String, List<HttpAnswer>> answers;
  final requests = <_Request>[];

  Future<HttpAnswer> send(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    String? body,
  }) async {
    requests.add((method: method, uri: uri, headers: headers, body: body));
    final queue = answers['$method ${uri.path}'];
    if (queue == null || queue.isEmpty) return (status: 404, body: '');
    return queue.length == 1 ? queue.single : queue.removeAt(0);
  }
}

HttpAnswer _ok(Object json) => (status: 200, body: jsonEncode(json));

final _key = parseRsaPrivateKey(
  File('test/import/fixtures/rsa/throwaway_pkcs8.pem').readAsStringSync(),
);

EnableBankingApi _api(_Server server) => EnableBankingApi(
  EnableBankingApp(
    id: 'app-id',
    key: _key,
    redirectUrl: 'https://example.org/back',
  ),
  server.send,
  now: () => DateTime.utc(2026, 12, 20, 10),
);

Map<String, Object?> _jwtPart(String jwt, int index) => jsonDecode(
  utf8.decode(base64Url.decode(base64Url.normalize(jwt.split('.')[index]))),
) as Map<String, Object?>;

void main() {
  test('every request carries a JWT signed for the application', () async {
    final server = _Server({
      'GET /application': [
        _ok({
          'name': 'Pécule',
          'kid': 'app-id',
          'environment': 'SANDBOX',
          'redirect_urls': ['https://example.org/back'],
          'active': true,
          'countries': ['FR'],
          'services': ['AIS'],
        }),
      ],
    });
    final application = await _api(server).application();
    expect(application.environment, BankEnvironment.sandbox);
    expect(application.redirectUrls, ['https://example.org/back']);
    expect(application.active, isTrue);

    final request = server.requests.single;
    expect('${request.uri}', 'https://api.enablebanking.com/application');
    final auth = request.headers[HttpHeaders.authorizationHeader]!;
    expect(auth, startsWith('Bearer '));
    final jwt = auth.substring(7);
    expect(_jwtPart(jwt, 0), {'typ': 'JWT', 'alg': 'RS256', 'kid': 'app-id'});
    final iat = DateTime.utc(2026, 12, 20, 10).millisecondsSinceEpoch ~/ 1000;
    expect(_jwtPart(jwt, 1), {
      'iss': 'enablebanking.com',
      'aud': 'api.enablebanking.com',
      'iat': iat,
      'exp': iat + 3600,
    });
    final [header, claims, signature] = jwt.split('.');
    expect(
      signature,
      base64Url
          .encode(signRs256(_key, utf8.encode('$header.$claims')))
          .replaceAll('=', ''),
    );
  });

  test('banks are those of a country, for private customers', () async {
    final server = _Server({
      'GET /aspsps': [
        _ok({
          'aspsps': [
            {
              'name': 'Revolut',
              'country': 'FR',
              'maximum_consent_validity': 15552000,
            },
            {'name': 'BNP Paribas', 'country': 'FR'},
          ],
        }),
      ],
    });
    final banks = await _api(server).banks('FR');
    expect([for (final b in banks) b.name], ['BNP Paribas', 'Revolut']);
    expect(banks.last.maxConsentDays, 180);
    expect(banks.first.maxConsentDays, isNull);
    expect(server.requests.single.uri.queryParameters, {
      'country': 'FR',
      'psu_type': 'personal',
      'service': 'AIS',
    });
  });

  test('an authorisation is asked for, then turned into a session', () async {
    final server = _Server({
      'POST /auth': [
        _ok({
          'url': 'https://bank.example/consent?x=1',
          'authorization_id': 'a1',
        }),
      ],
      'POST /sessions': [
        _ok({
          'session_id': 's1',
          'access': {'valid_until': '2027-06-18T10:00:00+00:00'},
          'aspsp': {'name': 'Revolut', 'country': 'FR'},
          'psu_type': 'personal',
          'accounts': [
            {
              'uid': 'u1',
              'identification_hash': 'h1',
              'name': 'Camille Martin',
              'details': 'Compte de Camille',
              'product': 'Compte Chèques',
              'cash_account_type': 'CACC',
              'currency': 'EUR',
              'account_id': {'iban': 'FR7630001007941234567890185'},
            },
            {
              'identification_hash': 'h2',
              'cash_account_type': 'SVGS',
              'currency': 'EUR',
            },
            {
              'uid': 'u3',
              'identification_hash': 'h3',
              'name': 'Camille Martin',
              'details': ' ',
              'product': 'Livret A',
              'cash_account_type': 'SVGS',
              'currency': 'EUR',
            },
            {
              'uid': 'u4',
              'identification_hash': 'h4',
              'name': 'Camille Martin',
              'cash_account_type': 'CARD',
              'currency': 'EUR',
            },
          ],
        }),
      ],
    });
    final api = _api(server);
    final url = await api.authorize(
      bank: const BankInfo(name: 'Revolut', country: 'FR'),
      validUntil: DateTime.utc(2027, 6, 18, 10),
      state: 'st',
      redirectUrl: 'https://example.org/back',
    );
    expect('$url', 'https://bank.example/consent?x=1');
    expect(jsonDecode(server.requests.first.body!), {
      'access': {'valid_until': '2027-06-18T10:00:00.000Z'},
      'aspsp': {'name': 'Revolut', 'country': 'FR'},
      'state': 'st',
      'redirect_url': 'https://example.org/back',
      'psu_type': 'personal',
      'language': 'fr',
    });

    final session = await api.openSession('the-code');
    expect(jsonDecode(server.requests.last.body!), {'code': 'the-code'});
    expect(session.id, 's1');
    expect(session.validUntil, DateTime.utc(2027, 6, 18, 10));
    // An account without a uid cannot be read: it is left out.
    expect([for (final a in session.accounts) a.uid], ['u1', 'u3', 'u4']);
    // Never the name of the holder.
    expect(
      [for (final a in session.accounts) a.name],
      ['Compte de Camille', 'Livret A', 'Carte de crédit'],
    );
    expect(session.accounts.first.iban, 'FR7630001007941234567890185');
    expect(session.accounts.last.type, 'CARD');
  });

  test('the balance given is a booked one when there is one', () async {
    final server = _Server({
      'GET /accounts/u1/balances': [
        _ok({
          'balances': [
            {
              'name': 'a',
              'balance_type': 'ITAV',
              'balance_amount': {'currency': 'EUR', 'amount': '99.00'},
            },
            {
              'name': 'b',
              'balance_type': 'CLBD',
              'balance_amount': {'currency': 'EUR', 'amount': '-1234.56'},
            },
          ],
        }),
      ],
      'GET /accounts/u2/balances': [
        _ok({'balances': []}),
      ],
    });
    expect(await _api(server).balance('u1'), -123456);
    expect(await _api(server).balance('u2'), isNull);
  });

  test('transactions are read page after page, booked ones only', () async {
    Map<String, Object?> line(
      String amount,
      String side, {
      String status = 'BOOK',
      List<String>? remittance,
      String? creditor,
      String? debtor,
    }) => {
      'transaction_amount': {'currency': 'EUR', 'amount': amount},
      'credit_debit_indicator': side,
      'status': status,
      'booking_date': '2026-12-14',
      'value_date': '2026-12-13',
      'remittance_information': ?remittance,
      if (creditor != null) 'creditor': {'name': creditor},
      if (debtor != null) 'debtor': {'name': debtor},
    };
    final server = _Server({
      'GET /accounts/u1/transactions': [
        _ok({
          'transactions': [
            line('23.60', 'DBIT', remittance: ['CB CARREFOUR', ' 14/12 ']),
            line('5.00', 'DBIT', status: 'PDNG', remittance: ['EN COURS']),
          ],
          'continuation_key': 'next',
        }),
        _ok({
          'transactions': [
            line('2950.00', 'CRDT', debtor: 'ACME SAS'),
            line('12.99', 'DBIT', creditor: 'Free Mobile'),
          ],
          'continuation_key': null,
        }),
      ],
    });
    final lines = await _api(server).transactions('u1', from: '2026-12-01');
    expect(
      [for (final l in lines) (l.date, l.amount, l.label)],
      [
        ('2026-12-14', -2360, 'CB CARREFOUR 14/12'),
        ('2026-12-14', 295000, 'ACME SAS'),
        ('2026-12-14', -1299, 'Free Mobile'),
      ],
    );
    expect(server.requests.first.uri.queryParameters, {
      'date_from': '2026-12-01',
    });
    expect(server.requests.last.uri.queryParameters, {
      'date_from': '2026-12-01',
      'continuation_key': 'next',
    });
  });

  test('a period the bank turns down is asked for as far as it goes', () async {
    HttpAnswer page(List<String> days, String? next) => _ok({
      'transactions': [
        for (final day in days)
          {
            'transaction_amount': {'currency': 'EUR', 'amount': '1.00'},
            'credit_debit_indicator': 'DBIT',
            'status': 'BOOK',
            'booking_date': day,
            'remittance_information': ['CB'],
          },
      ],
      'continuation_key': next,
    });
    const refusal = (
      status: 422,
      body: '{"message": "Wrong transactions period requested"}',
    );
    final server = _Server({
      'GET /accounts/u1/transactions': [
        refusal,
        page(['2026-01-31', '2026-10-02'], 'next'),
        page(['2026-12-14'], null),
      ],
    });
    final lines = await _api(server).transactions('u1', from: '2026-02-01');
    // Nothing from before the day asked for.
    expect([for (final l in lines) l.date], ['2026-10-02', '2026-12-14']);
    expect(
      [for (final r in server.requests) r.uri.queryParameters],
      [
        {'date_from': '2026-02-01'},
        {'date_from': '2026-02-01', 'strategy': 'longest'},
        {
          'date_from': '2026-02-01',
          'strategy': 'longest',
          'continuation_key': 'next',
        },
      ],
    );

    // Refused both ways, it says why; refused access is not asked again.
    final refusing = _Server({
      'GET /accounts/u1/transactions': [refusal],
    });
    await expectLater(
      _api(refusing).transactions('u1', from: '2026-02-01'),
      throwsA(
        isA<BankApiException>().having(
          (e) => e.message,
          'message',
          'Wrong transactions period requested',
        ),
      ),
    );
    expect(refusing.requests.length, 2);
    final closed = _Server({
      'GET /accounts/u1/transactions': [(status: 401, body: '{}')],
    });
    await expectLater(
      _api(closed).transactions('u1', from: '2026-02-01'),
      throwsA(isA<BankApiException>()),
    );
    expect(closed.requests.length, 1);
  });

  test('the whole history is asked for without a first day', () async {
    HttpAnswer page(String? next) =>
        _ok({'transactions': [], 'continuation_key': next});
    final server = _Server({
      // An empty page may still have a next one.
      'GET /accounts/u1/transactions': [page('next'), page(null)],
      'GET /accounts/u2/transactions': [page('again')],
    });
    expect(await _api(server).history('u1'), isEmpty);
    expect(
      [for (final r in server.requests) r.uri.queryParameters],
      [
        {'strategy': 'longest'},
        {'strategy': 'longest', 'continuation_key': 'next'},
      ],
    );
    // One that never ends is not taken for a whole one.
    await expectLater(
      _api(server).history('u2'),
      throwsA(isA<BankApiException>()),
    );
  });

  test('the payments an account allows are not its name', () async {
    final server = _Server({
      'POST /sessions': [
        _ok({
          'session_id': 's',
          'access': {'valid_until': '2027-06-18T00:00:00Z'},
          'accounts': [
            for (final (uid, product) in [('a', null), ('b', 'Livret A')])
              {
                'uid': uid,
                'identification_hash': uid,
                'details': 'features:IP,SCT',
                'product': product,
                'cash_account_type': 'CACC',
              },
          ],
        }),
      ],
    });
    final session = await _api(server).openSession('code');
    expect(
      [for (final a in session.accounts) a.name],
      ['Compte courant', 'Livret A'],
    );
  });

  test('a line without a booking date takes the value date', () {
    final line = enableBankingLine({
      'transaction_amount': {'currency': 'EUR', 'amount': '1.5'},
      'credit_debit_indicator': 'DBIT',
      'status': 'BOOK',
      'value_date': '2026-12-10',
      'note': 'Frais',
    })!;
    expect((line.date, line.amount, line.label), ('2026-12-10', -150, 'Frais'));
    expect(
      enableBankingLine({
        'transaction_amount': {'currency': 'EUR', 'amount': 'x'},
        'credit_debit_indicator': 'DBIT',
        'status': 'BOOK',
      })!.readable,
      isFalse,
    );
  });

  test('a line keeps the bank\'s entry reference', () {
    Map<String, Object?> json([Object? reference]) => {
      'transaction_amount': {'currency': 'EUR', 'amount': '4.80'},
      'credit_debit_indicator': 'DBIT',
      'status': 'BOOK',
      'booking_date': '2026-12-14',
      'remittance_information': ['CB BOULANGERIE'],
      'entry_reference': ?reference,
    };
    expect(
      enableBankingLine(json(' 2026121400017 '))!.reference,
      '2026121400017',
    );
    expect(enableBankingLine(json())!.reference, isNull);
    expect(enableBankingLine(json(''))!.reference, isNull);
  });

  test('a session opened earlier gives its accounts again', () async {
    Map<String, Object?> session(String status) => {
      'status': status,
      'access': {'valid_until': '2027-06-18T10:00:00.000000+00:00'},
      'accounts': ['u1'],
    };
    final server = _Server({
      'GET /sessions/s1': [
        _ok(session('AUTHORIZED')),
        _ok(session('REVOKED')),
        (status: 404, body: '{}'),
        (status: 503, body: ''),
      ],
      'GET /accounts/u1/details': [
        _ok({
          'uid': 'u1',
          'identification_hash': 'h1',
          'product': 'Livret A',
          'cash_account_type': 'SVGS',
        }),
      ],
    });
    final api = _api(server);
    final open = (await api.session('s1'))!;
    expect((open.id, open.validUntil), ('s1', DateTime.utc(2027, 6, 18, 10)));
    final account = open.accounts.single;
    expect(
      (account.uid, account.hash, account.name, account.type),
      ('u1', 'h1', 'Livret A', 'SVGS'),
    );
    expect(await api.session('s1'), isNull);
    expect(await api.session('s1'), isNull);
    await expectLater(api.session('s1'), throwsA(isA<BankApiException>()));
  });

  test('a session is closed with DELETE', () async {
    final server = _Server({
      'DELETE /sessions/s1': [
        _ok({'message': 'OK'}),
      ],
    });
    await _api(server).closeSession('s1');
    expect(server.requests.single.method, 'DELETE');
  });

  test('failures come back as the problem they are', () async {
    Future<BankProblem?> problem(HttpAnswer answer) async {
      try {
        await _api(
          _Server({
            'GET /application': [answer],
          }),
        ).application();
        return null;
      } on BankApiException catch (e) {
        return e.problem;
      }
    }

    expect(
      await problem((status: 401, body: '{"message":"bad jwt"}')),
      BankProblem.refused,
    );
    expect(await problem((status: 403, body: '')), BankProblem.refused);
    expect(await problem((status: 429, body: '')), BankProblem.tooMany);
    expect(await problem((status: 422, body: '{}')), BankProblem.rejected);
    expect(await problem((status: 500, body: '')), BankProblem.unreachable);
    expect(await problem((status: 200, body: 'nope')), BankProblem.unreachable);
    expect(await problem((status: 200, body: '[]')), BankProblem.unreachable);

    final refused = _Server({
      'GET /application': [(status: 401, body: '{"message":"bad jwt"}')],
    });
    await expectLater(
      _api(refused).application(),
      throwsA(
        isA<BankApiException>().having((e) => e.message, 'message', 'bad jwt'),
      ),
    );

    Future<HttpAnswer> offline(
      String method,
      Uri uri, {
      required Map<String, String> headers,
      String? body,
    }) => throw const SocketException('offline');
    await expectLater(
      EnableBankingApi(
        EnableBankingApp(id: 'a', key: _key, redirectUrl: 'https://e.org'),
        offline,
      ).banks('FR'),
      throwsA(
        isA<BankApiException>().having(
          (e) => e.problem,
          'problem',
          BankProblem.unreachable,
        ),
      ),
    );

    final malformed = _Server({
      'GET /aspsps': [
        _ok({
          'aspsps': [
            {'country': 'FR'},
          ],
        }),
      ],
    });
    await expectLater(
      _api(malformed).banks('FR'),
      throwsA(isA<BankApiException>()),
    );
  });

  group('the address the bank sends back to', () {
    test('gives the code of the authorisation started', () {
      final back = readBankReturn(
        'https://example.org/back?code=abc&state=st',
        state: 'st',
      );
      expect(back, isA<BankCode>().having((b) => b.code, 'code', 'abc'));
    });

    test('from another authorisation is refused', () {
      expect(
        readBankReturn('https://e.org/?code=abc&state=other', state: 'st'),
        isA<BankForeign>(),
      );
      expect(
        readBankReturn('https://e.org/?code=abc', state: 'st'),
        isA<BankForeign>(),
      );
    });

    test('says why the bank said no', () {
      expect(
        readBankReturn(
          'https://e.org/?error=access_denied&error_description=Refus&state=st',
          state: 'st',
        ),
        isA<BankDenied>().having((b) => b.reason, 'reason', 'Refus'),
      );
    });

    test('without a code is nothing', () {
      expect(readBankReturn('', state: 'st'), isNull);
      expect(readBankReturn('https://e.org/?state=st', state: 'st'), isNull);
      expect(readBankReturn('::', state: 'st'), isNull);
    });
  });

  test('a bank line takes its sign from the side of the account', () {
    expect(
      bankLine(date: '2026-12-01', amount: '10.00', debit: true, label: 'x'),
      isA<StatementLine>().having((l) => l.amount, 'amount', -1000),
    );
    expect(
      bankLine(
        date: '2026-12-01',
        amount: '-10.00',
        debit: false,
        label: 'x',
      ).amount,
      1000,
    );
  });
}
