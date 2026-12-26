import 'statement.dart';

/// Where an aggregator's application runs: on test banks or real ones.
enum BankEnvironment { sandbox, production }

/// The aggregator's own description of the application that signs the
/// requests.
class BankApplication {
  const BankApplication({
    required this.name,
    required this.environment,
    required this.redirectUrls,
    required this.active,
  });

  final String name;
  final BankEnvironment? environment;
  final List<String> redirectUrls;
  final bool active;
}

/// A bank the aggregator can reach.
class BankInfo {
  const BankInfo({
    required this.name,
    required this.country,
    this.maxConsentDays,
  });

  final String name;

  /// Two-letter ISO 3166 code.
  final String country;

  /// The longest consent the bank grants; null when it does not say.
  final int? maxConsentDays;
}

/// An account the user shared during an authorisation.
class RemoteAccount {
  const RemoteAccount({
    required this.uid,
    required this.hash,
    required this.name,
    required this.type,
    this.iban,
    this.currency,
  });

  /// What balances and transactions are asked for with, in this session.
  final String uid;

  /// Stays the same for the same account across sessions: renewing a
  /// consent finds its links again with it.
  final String hash;
  final String name;

  /// ISO 20022 cash account type: `CACC`, `CARD`, `CASH`, `LOAN`, `SVGS`
  /// or `OTHR`.
  final String type;
  final String? iban;
  final String? currency;
}

/// What an authorisation gave access to.
class BankSession {
  const BankSession({
    required this.id,
    required this.validUntil,
    required this.accounts,
  });

  final String id;
  final DateTime validUntil;
  final List<RemoteAccount> accounts;
}

/// Why the aggregator could not answer.
enum BankProblem {
  /// The credentials of the application or the consent were refused (401,
  /// 403).
  refused,

  /// Too many requests (429).
  tooMany,

  /// The request was turned down as it stands (400, 404, 422).
  rejected,

  /// No answer, a server error, or one that is not what the documentation
  /// describes.
  unreachable,
}

class BankApiException implements Exception {
  const BankApiException(this.problem, [this.message]);

  final BankProblem problem;

  /// The aggregator's own explanation, when it gave one.
  final String? message;

  @override
  String toString() => 'BankApiException($problem, $message)';
}

/// The read-only access to bank accounts that bank sync goes through. The
/// app talks to it alone, so that tests can stand in for the network.
abstract interface class BankApi {
  Future<BankApplication> application();

  /// The banks of [country] that private customers can connect.
  Future<List<BankInfo>> banks(String country);

  /// Starts an authorisation at [bank] and returns the address where the
  /// user grants it. The bank then sends the browser to [redirectUrl] with
  /// a code and [state].
  Future<Uri> authorize({
    required BankInfo bank,
    required DateTime validUntil,
    required String state,
    required String redirectUrl,
  });

  /// Turns the code of an authorisation into a session.
  Future<BankSession> openSession(String code);

  /// The session [sessionId], opened earlier; null when it no longer gives
  /// access to anything.
  Future<BankSession?> session(String sessionId);

  /// The booked balance of an account, in cents; null when the bank gives
  /// none.
  Future<int?> balance(String accountUid);

  /// The booked transactions of an account since [from], `YYYY-MM-DD`, or
  /// since the first day the bank still gives when that is later.
  Future<List<StatementLine>> transactions(
    String accountUid, {
    required String from,
  });

  /// Every booked transaction of an account the bank gives. Meant for the
  /// moment after an authorisation: many banks give less an hour later.
  Future<List<StatementLine>> history(String accountUid);

  /// Ends a session: the consent is withdrawn.
  Future<void> closeSession(String sessionId);
}

/// What the redirection after an authorisation carried: a code, or why
/// there is none.
sealed class BankReturn {
  const BankReturn();
}

class BankCode extends BankReturn {
  const BankCode(this.code);

  final String code;
}

/// The bank or the user turned the authorisation down.
class BankDenied extends BankReturn {
  const BankDenied(this.reason);

  final String reason;
}

/// The address does not come from the authorisation that was started.
class BankForeign extends BankReturn {
  const BankForeign();
}

/// Reads the address the bank sent the browser back to, as the user pasted
/// it. Its parameters follow RFC 6749: `code` and `state`, or `error` and
/// `error_description`.
BankReturn? readBankReturn(String pasted, {required String state}) {
  final text = pasted.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  final query = uri.queryParameters;
  if (query['state'] != null && query['state'] != state) {
    return const BankForeign();
  }
  if (query['error'] case final error?) {
    return BankDenied(query['error_description'] ?? error);
  }
  final code = query['code'];
  if (code == null || code.isEmpty) return null;
  if (query['state'] == null) return const BankForeign();
  return BankCode(code);
}

/// A statement line from the fields of an aggregator's transaction.
StatementLine bankLine({
  required String? date,
  required String amount,
  required bool debit,
  required String label,
  String? reference,
}) {
  final cents = parseStatementAmount(amount, decimalComma: false)?.abs();
  return StatementLine(
    date: date,
    amount: cents == null ? null : (debit ? -cents : cents),
    label: label,
    reference: reference == null || reference.isEmpty ? null : reference,
  );
}
