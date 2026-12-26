import 'dart:convert';

import '../budget/budget_math.dart';
import '../core/month.dart';
import '../data/database.dart';
import 'bank_api.dart';
import 'rsa.dart';

/// What the interval between two syncs is counted in.
enum BankUnit {
  minutes('m', Duration(minutes: 1)),
  hours('h', Duration(hours: 1)),
  days('d', Duration(days: 1)),
  weeks('w', Duration(days: 7));

  const BankUnit(this.code, this.length);

  final String code;
  final Duration length;
}

/// How often a connection is synced without being asked.
class BankFrequency {
  const BankFrequency.every(this.count, this.unit);

  static const manual = BankFrequency.every(0, BankUnit.hours);
  static const every6h = BankFrequency.every(6, BankUnit.hours);
  static const daily = BankFrequency.every(1, BankUnit.days);

  /// Offered as they are; any other is the user's own.
  static const presets = [manual, every6h, daily];

  static const shortest = Duration(minutes: 15);
  static const longest = Duration(days: 365);

  final int count;
  final BankUnit unit;

  /// Null when only the user starts a sync.
  Duration? get interval => count == 0 ? null : unit.length * count;

  bool get valid => switch (interval) {
    null => false,
    final interval => interval >= shortest && interval <= longest,
  };

  /// What the database keeps. Versions of the app that only know the presets
  /// read any other name as [every6h].
  String get name => this == manual
      ? 'manual'
      : this == daily
      ? 'daily'
      : 'every$count${unit.code}';

  @override
  bool operator ==(Object other) =>
      other is BankFrequency && other.count == count && other.unit == unit;

  @override
  int get hashCode => Object.hash(count, unit);
}

final _everyName = RegExp(r'^every(\d{1,6})([mhdw])$');

BankFrequency frequencyOf(String? name) {
  if (name == BankFrequency.manual.name) return BankFrequency.manual;
  if (name == BankFrequency.daily.name) return BankFrequency.daily;
  final match = _everyName.firstMatch(name ?? '');
  if (match == null) return BankFrequency.every6h;
  final read = BankFrequency.every(
    int.parse(match[1]!),
    BankUnit.values.firstWhere((u) => u.code == match[2]),
  );
  return read.valid ? read : BankFrequency.every6h;
}

/// Below this, a day holds more syncs than the four that many banks allow
/// when their customer is not there to ask, as the FAQ of Enable Banking has
/// it.
const bankSafeInterval = Duration(hours: 6);

/// How often an open app looks for connections that are due.
const bankCheckEvery = Duration(minutes: 5);

/// How long after a failed attempt the automatic sync tries again.
const bankRetryAfter = Duration(hours: 1);

/// Whether a connection synced last at [lastSuccess], and last tried at
/// [lastAttempt], is due for an automatic sync at [now].
bool bankSyncDue({
  required BankFrequency frequency,
  required DateTime? lastSuccess,
  required DateTime? lastAttempt,
  required DateTime now,
}) {
  final interval = frequency.interval;
  if (interval == null) return false;
  final failed =
      lastAttempt != null &&
      (lastSuccess == null || lastAttempt.isAfter(lastSuccess));
  if (failed && now.difference(lastAttempt) < bankRetryAfter) return false;
  // A sync is recorded a moment after the check that started it: held to the
  // exact interval, the next one would always miss its check by that moment.
  return lastSuccess == null ||
      now.difference(lastSuccess) >= interval - bankCheckEvery ~/ 2;
}

/// Lines a bank books late can still arrive dated before the last sync:
/// each sync asks again for this many days before it.
const bankOverlapDays = 7;

/// The first day to ask for the transactions of a bank account linked to
/// [accountId], given what was [last] read of it. A start moved earlier since
/// then is read again from its new day, and so is a bank account linked to
/// another account: that one holds none of the lines read before.
String bankSyncFrom({
  required String since,
  required String? accountId,
  LinkSync? last,
}) {
  if (last == null ||
      since.compareTo(last.since) < 0 ||
      (last.account != null && last.account != accountId)) {
    return since;
  }
  final back = dayKey(
    last.success.subtract(const Duration(days: bankOverlapDays)),
  );
  return back.compareTo(since) > 0 ? back : since;
}

/// The first day a bank account linked to [accountId] is read from: the 1st
/// of the month, or the last day the account holds a transaction of when that
/// is earlier, so that no day is missed. What comes before its opening
/// balance is in that balance already.
String linkStart(
  String accountId,
  Iterable<TransactionRow> transactions,
  DateTime today,
) {
  final now = dayKey(today);
  String? last;
  String? opening;
  for (final t in transactions) {
    final date = t.date;
    if (t.deleted || t.accountId != accountId || date == null) continue;
    if (date.compareTo(now) > 0) continue;
    if (last == null || date.compareTo(last) > 0) last = date;
    if (t.payee == openingPayee &&
        (opening == null || date.compareTo(opening) > 0)) {
      opening = date;
    }
  }
  var start = dayKey(DateTime(today.year, today.month));
  if (last != null && last.compareTo(start) < 0) start = last;
  if (opening != null && opening.compareTo(start) > 0) start = opening;
  return start;
}

/// The account of [among] a bank account most likely is: the one that bears
/// one of [names], else the only one that holds [balance]. An empty account
/// says nothing by its balance.
String? likelyAccount(
  List<({String id, String name, int balance})> among, {
  required Iterable<String> names,
  int? balance,
}) {
  final wanted = {for (final n in names) n.trim().toLowerCase()};
  final named = among
      .where((a) => wanted.contains(a.name.trim().toLowerCase()))
      .firstOrNull;
  if (named != null) return named.id;
  if (balance == null || balance == 0) return null;
  final same = [
    for (final a in among)
      if (a.balance == balance) a.id,
  ];
  return same.length == 1 ? same.single : null;
}

/// `FR76 •••• 4417`: enough to tell accounts apart, not to pay into one.
String? maskIban(String? iban) {
  final compact = iban?.replaceAll(RegExp(r'\s'), '') ?? '';
  if (compact.length < 8) return null;
  return '${compact.substring(0, 4)} •••• '
      '${compact.substring(compact.length - 4)}';
}

/// The type an account created for a bank account gets, from its ISO 20022
/// cash account type, and its kind.
(String, String) accountTypeOfBank(String cashType) => switch (cashType) {
  'SVGS' => ('Épargne', 'cash'),
  'CARD' => ('Carte de crédit', 'credit'),
  'LOAN' => ('Prêt', 'tracking'),
  'CASH' => ('Espèces', 'cash'),
  _ => ('Compte courant', 'cash'),
};

/// Where a bank sends the browser back unless the user chose elsewhere: a page
/// that hands the answer to [localBankReturn], since Enable Banking refuses
/// this device's own address to the applications that reach real banks.
/// Published from `docs/bank/index.html`. Users declare it as it is, so
/// changing it breaks the applications already set.
const bankReturnRelay = 'https://datahearth.github.io/pecule/bank/';

/// Where this device waits for that answer. The published page leads here for
/// every version of the app.
const localBankReturn = 'http://localhost:47801/bank';

/// Where to wait on this device for an authorisation that comes back to [uri];
/// null when it leads elsewhere.
Uri? localReturn(Uri uri) {
  if ('$uri' == bankReturnRelay) return Uri.parse(localBankReturn);
  final local =
      uri.scheme == 'http' &&
      uri.hasPort &&
      (uri.host == 'localhost' || uri.host == '127.0.0.1');
  return local ? uri : null;
}

/// The application this device signs its requests to the aggregator with.
/// Kept on this device only: the private key is never journaled, so never
/// shared, backed up or kept in the history.
class BankAppSettings {
  const BankAppSettings({
    this.id = '',
    this.pem = '',
    this.keyName = '',
    this.redirectUrl = bankReturnRelay,
    this.environment,
    this.checkedAt,
  });

  factory BankAppSettings.fromJson(Map<String, Object?> json) =>
      BankAppSettings(
        id: json['id'] as String? ?? '',
        pem: json['pem'] as String? ?? '',
        keyName: json['keyName'] as String? ?? '',
        redirectUrl: switch (json['redirectUrl']) {
          final String url when url.trim().isNotEmpty => url,
          _ => bankReturnRelay,
        },
        environment: BankEnvironment.values
            .where((e) => e.name == json['environment'])
            .firstOrNull,
        checkedAt: DateTime.tryParse(json['checkedAt'] as String? ?? ''),
      );

  final String id;
  final String pem;
  final String keyName;
  final String redirectUrl;

  /// What the aggregator said of the application the last time it was
  /// tested; null before that.
  final BankEnvironment? environment;
  final DateTime? checkedAt;

  RsaPrivateKey? get key {
    if (pem.isEmpty) return null;
    try {
      return parseRsaPrivateKey(pem);
    } on FormatException {
      return null;
    }
  }

  /// Everything a request needs is there.
  bool get complete => id.trim().isNotEmpty && key != null;

  BankAppSettings copyWith({
    String? id,
    String? pem,
    String? keyName,
    String? redirectUrl,
    BankEnvironment? environment,
    DateTime? checkedAt,
    bool forgetCheck = false,
  }) => BankAppSettings(
    id: id ?? this.id,
    pem: pem ?? this.pem,
    keyName: keyName ?? this.keyName,
    redirectUrl: redirectUrl ?? this.redirectUrl,
    environment: forgetCheck ? null : environment ?? this.environment,
    checkedAt: forgetCheck ? null : checkedAt ?? this.checkedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'pem': pem,
    'keyName': keyName,
    'redirectUrl': redirectUrl,
    'environment': environment?.name,
    'checkedAt': checkedAt?.toIso8601String(),
  };
}

/// The reading a bank agreed to, whose budget was deleted: another budget can
/// take it up without asking the bank again.
class BankConsent {
  const BankConsent({
    required this.sessionId,
    required this.bank,
    required this.validUntil,
  });

  factory BankConsent.fromJson(Map<String, Object?> json) => BankConsent(
    sessionId: json['session']! as String,
    bank: BankInfo(
      name: json['bank']! as String,
      country: json['country']! as String,
    ),
    validUntil: DateTime.parse(json['until']! as String),
  );

  final String sessionId;
  final BankInfo bank;
  final DateTime validUntil;

  Map<String, Object?> toJson() => {
    'session': sessionId,
    'bank': bank.name,
    'country': bank.country,
    'until': validUntil.toUtc().toIso8601String(),
  };
}

/// What one sync of a connection did.
class BankLogEntry {
  const BankLogEntry({
    required this.at,
    required this.bank,
    this.connection = '',
    this.added = 0,
    this.problem,
    this.expired = false,
    this.closed = false,
  });

  factory BankLogEntry.fromJson(Map<String, Object?> json) => BankLogEntry(
    at: DateTime.parse(json['at']! as String),
    bank: json['bank'] as String? ?? '',
    connection: json['connection'] as String? ?? '',
    added: json['added'] as int? ?? 0,
    problem: BankProblem.values
        .where((p) => p.name == json['problem'])
        .firstOrNull,
    expired: json['expired'] as bool? ?? false,
    closed: json['closed'] as bool? ?? false,
  );

  final DateTime at;
  final String bank;

  /// The id of the connection synced.
  final String connection;
  final int added;
  final BankProblem? problem;

  /// Skipped: the consent had run out.
  final bool expired;

  /// The connection was let go, and its consent ended at the bank: undoing
  /// that brings back a connection the bank no longer answers for.
  final bool closed;

  bool get failed => problem != null || expired || closed;

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'bank': bank,
    'connection': connection,
    'added': added,
    if (problem != null) 'problem': problem!.name,
    if (expired) 'expired': true,
    if (closed) 'closed': true,
  };

  static List<BankLogEntry> decode(String? text) {
    if (text == null) return const [];
    return [
      for (final e in jsonDecode(text) as List)
        BankLogEntry.fromJson(e as Map<String, Object?>),
    ];
  }
}

/// When a sync of a connection last succeeded and was last tried, on this
/// device, and how far back each of its links was last read in full.
typedef BankSyncTimes = ({
  DateTime? success,
  DateTime? attempt,
  Map<String, LinkSync> links,
});

/// When a link was last read in full, from which day, and into which account.
/// The account is null on what earlier versions of the app recorded.
typedef LinkSync = ({DateTime success, String since, String? account});

/// The day a link was read from, and the account its lines went to.
typedef LinkRead = ({String since, String account});

/// Where an account shared by the bank goes.
sealed class BankTarget {
  const BankTarget();
}

/// Into an account of the budget.
class IntoAccount extends BankTarget {
  const IntoAccount(this.accountId);

  final String accountId;

  @override
  bool operator ==(Object other) =>
      other is IntoAccount && other.accountId == accountId;

  @override
  int get hashCode => accountId.hashCode;
}

/// Into a new account, named after the bank's.
class NewAccount extends BankTarget {
  const NewAccount();

  @override
  bool operator ==(Object other) => other is NewAccount;

  @override
  int get hashCode => 1;
}

/// Not brought in.
class SkipAccount extends BankTarget {
  const SkipAccount();

  @override
  bool operator ==(Object other) => other is SkipAccount;

  @override
  int get hashCode => 2;
}

/// One account of a new session and what the user chose for it.
class BankLinkPlan {
  const BankLinkPlan({
    required this.account,
    required this.target,
    required this.since,
    this.balance,
  });

  final RemoteAccount account;
  final BankTarget target;

  /// `YYYY-MM-DD`.
  final String since;

  /// The booked balance the bank gave, in cents.
  final int? balance;

  BankLinkPlan copyWith({BankTarget? target, String? since}) => BankLinkPlan(
    account: account,
    target: target ?? this.target,
    since: since ?? this.since,
    balance: balance,
  );
}

/// The target proposed for [account]: its account of the budget when a
/// renewal finds it linked already, else the account of the budget that
/// bears its name, else a new one. One the user left unlinked stays so.
BankTarget proposedTarget(
  RemoteAccount account, {
  required List<AccountRow> accounts,
  required List<BankLinkRow> links,
  String? connectionId,
}) {
  final live = {
    for (final a in accounts)
      if (!a.deleted) a.id: a,
  };
  final held = links
      .where(
        (l) =>
            !l.deleted &&
            l.connectionId == connectionId &&
            l.hash == account.hash,
      )
      .firstOrNull;
  if (live.containsKey(held?.accountId)) return IntoAccount(held!.accountId!);
  final taken = {
    for (final l in links)
      if (!l.deleted) l.accountId,
  };
  final named = live.values
      .where(
        (a) =>
            a.kind != 'tracking' &&
            !taken.contains(a.id) &&
            a.name.toLowerCase() == account.name.toLowerCase(),
      )
      .firstOrNull;
  if (named != null) return IntoAccount(named.id);
  return held != null && held.accountId == null
      ? const SkipAccount()
      : const NewAccount();
}

/// The bank [accountId] is synced from, if any.
String? linkedBankOf(
  String accountId, {
  required List<BankConnectionRow> connections,
  required List<BankLinkRow> links,
}) {
  for (final l in links) {
    if (l.deleted || l.accountId != accountId) continue;
    for (final b in connections) {
      if (!b.deleted && b.id == l.connectionId) return b.bank;
    }
  }
  return null;
}

/// How a connection stands, for its tag.
enum BankStatus { connected, renewSoon, failing, expired }

/// Days before the end of a consent from which it asks to be renewed.
const bankRenewNotice = 14;

/// Calendar days from [now] to [until], both on this device's calendar:
/// counted in hours, a consent given at midnight UTC would gain or lose a
/// day with the time zone. Zero once [until] has passed, one at least
/// before that.
int consentDaysUntil(DateTime until, DateTime now) {
  if (!until.isAfter(now)) return 0;
  final end = until.toLocal();
  final days = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return days < 1 ? 1 : days;
}

int? consentDaysLeft(BankConnectionRow connection, DateTime now) {
  final until = DateTime.tryParse(connection.validUntil ?? '');
  return until == null ? null : consentDaysUntil(until, now);
}

BankStatus bankStatus(
  BankConnectionRow connection, {
  required DateTime now,
  BankLogEntry? last,
}) {
  final left = consentDaysLeft(connection, now);
  if (left == null || left == 0 || (last?.closed ?? false)) {
    return BankStatus.expired;
  }
  if (last != null && last.failed) return BankStatus.failing;
  if (left <= bankRenewNotice) return BankStatus.renewSoon;
  return BankStatus.connected;
}

/// What bank sync keeps of a budget on this device only.
class BankDeviceState {
  const BankDeviceState({this.log = const [], this.times = const {}});

  /// Latest first.
  final List<BankLogEntry> log;

  /// By connection id.
  final Map<String, BankSyncTimes> times;

  /// The latest entry of the connection [connectionId] in the log.
  BankLogEntry? lastOf(String connectionId) =>
      log.where((e) => e.connection == connectionId).firstOrNull;
}
