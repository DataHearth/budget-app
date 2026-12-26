import 'dart:async';
import 'dart:io';

import 'package:pecule/app/bank_return.dart';
import 'package:pecule/import/bank_api.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/import/statement.dart';

/// A throwaway key, made for the tests: see test/import/rsa_test.dart.
final testPem = File('test/import/fixtures/rsa/throwaway_pkcs8.pem')
    .readAsStringSync();

const testRedirect = 'https://example.org/retour';

/// An application set on this device, complete enough to sign requests.
final testBankApp = BankAppSettings(
  id: '11111111-2222-3333-4444-555555555555',
  pem: testPem,
  keyName: 'pecule.pem',
  redirectUrl: testRedirect,
);

/// Stands in for the browser that comes back to this device.
class FakeBankReturn implements BankReturnListener {
  final _back = Completer<Uri>();
  var closed = false;

  void comeBack(Uri address) => _back.complete(address);

  @override
  int get port => 47801;

  @override
  Future<Uri> get arrived => _back.future;

  @override
  Future<void> close() async => closed = true;
}

const testAccounts = [
  RemoteAccount(
    uid: 'uid-courant',
    hash: 'hash-courant',
    name: 'Compte courant',
    type: 'CACC',
    iban: 'FR7612345000019876543214417',
  ),
  RemoteAccount(
    uid: 'uid-livret',
    hash: 'hash-livret',
    name: 'Livret Bleu',
    type: 'SVGS',
    iban: 'FR7612345000011111111119021',
  ),
];

/// Stands in for the aggregator: answers from what the test sets, and
/// records what it was asked.
class FakeBankApi implements BankApi {
  BankApplication application_ = const BankApplication(
    name: 'Pécule',
    environment: BankEnvironment.sandbox,
    redirectUrls: [testRedirect],
    active: true,
  );
  List<BankInfo> bankList = const [
    BankInfo(name: 'Banque Populaire', country: 'FR', maxConsentDays: 180),
    BankInfo(name: 'BNP Paribas', country: 'FR', maxConsentDays: 90),
    BankInfo(name: 'Revolut', country: 'FR'),
  ];
  List<RemoteAccount> accounts = testAccounts;
  Map<String, List<StatementLine>> lines = {};
  Map<String, int> balances = {};
  DateTime validUntil = DateTime.utc(2027, 6, 18);
  String goodCode = 'code-ok';
  Uri authUrl = Uri.parse('https://bank.example/consent?id=1');

  /// When set, every request fails so.
  BankProblem? fail;

  /// When set, only the whole history of an account fails so.
  BankProblem? historyFail;

  final calls = <String>[];
  String? lastState;
  DateTime? lastValidUntil;
  String? lastRedirect;
  final transactionsFrom = <String, String>{};
  var sessions = 0;

  void _check(String call) {
    calls.add(call);
    if (fail case final problem?) throw BankApiException(problem);
  }

  @override
  Future<BankApplication> application() async {
    _check('application');
    return application_;
  }

  @override
  Future<List<BankInfo>> banks(String country) async {
    _check('banks $country');
    return [
      for (final b in bankList)
        if (b.country == country) b,
    ];
  }

  @override
  Future<Uri> authorize({
    required BankInfo bank,
    required DateTime validUntil,
    required String state,
    required String redirectUrl,
  }) async {
    _check('authorize ${bank.name}');
    lastState = state;
    lastValidUntil = validUntil;
    lastRedirect = redirectUrl;
    return authUrl;
  }

  @override
  Future<BankSession> openSession(String code) async {
    _check('session $code');
    if (code != goodCode) throw const BankApiException(BankProblem.rejected);
    sessions++;
    return BankSession(
      id: 'session-$sessions',
      validUntil: validUntil,
      accounts: accounts,
    );
  }

  /// Whether the bank still honours the sessions opened earlier.
  var honours = true;

  @override
  Future<BankSession?> session(String sessionId) async {
    _check('resume $sessionId');
    return honours
        ? BankSession(id: sessionId, validUntil: validUntil, accounts: accounts)
        : null;
  }

  @override
  Future<int?> balance(String accountUid) async {
    _check('balance $accountUid');
    return balances[accountUid];
  }

  @override
  Future<List<StatementLine>> transactions(
    String accountUid, {
    required String from,
  }) async {
    _check('transactions $accountUid');
    transactionsFrom[accountUid] = from;
    return [
      for (final l in lines[accountUid] ?? const <StatementLine>[])
        if (l.date == null || l.date!.compareTo(from) >= 0) l,
    ];
  }

  @override
  Future<List<StatementLine>> history(String accountUid) async {
    _check('history $accountUid');
    if (historyFail case final problem?) throw BankApiException(problem);
    return lines[accountUid] ?? const [];
  }

  @override
  Future<void> closeSession(String sessionId) async {
    _check('close $sessionId');
  }
}
