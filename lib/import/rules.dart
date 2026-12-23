import '../data/database.dart';

/// How a rule reads a bank label, whatever the case.
enum RuleKind {
  equals,
  startsWith,
  endsWith,
  contains,
  regex;

  static RuleKind of(String name) =>
      values.where((k) => k.name == name).firstOrNull ?? contains;

  /// The more of the label a kind pins down, the more it says.
  int get precision => switch (this) {
    equals => 3,
    startsWith || endsWith => 2,
    contains => 1,
    regex => 0,
  };
}

/// What a rule asks of a bank line, before it is saved.
typedef RuleDraft = ({
  RuleKind kind,
  String pattern,
  String? accountId,
  int? amountMin,
  int? amountMax,
});

final _regexes = <String, RegExp?>{};

/// Every prefix typed in the rule editor goes through [_regex]: past this
/// size the cache starts over rather than keep them all.
const _regexCacheSize = 256;

RegExp? _regex(String pattern) {
  if (_regexes.length >= _regexCacheSize && !_regexes.containsKey(pattern)) {
    _regexes.clear();
  }
  return _regexes.putIfAbsent(pattern, () {
    try {
      return RegExp(pattern, caseSensitive: false);
    } on FormatException {
      return null;
    }
  });
}

/// Whether [pattern] can be saved as a rule of [kind].
bool validPattern(RuleKind kind, String pattern) =>
    pattern.trim().isNotEmpty &&
    (kind != RuleKind.regex || _regex(pattern.trim()) != null);

/// Whether [rule] catches the bank line labelled [label], of [amount] in
/// cents, on the account [accountId].
bool ruleMatches(
  PayeeRuleRow rule,
  String label, {
  int? amount,
  String? accountId,
}) {
  if (rule.deleted) return false;
  final pattern = rule.pattern.trim();
  if (pattern.isEmpty) return false;
  if (rule.accountId != null && rule.accountId != accountId) return false;
  if (rule.amountMin != null || rule.amountMax != null) {
    if (amount == null) return false;
    final size = amount.abs();
    if (size < (rule.amountMin ?? 0)) return false;
    if (rule.amountMax case final max? when size > max) return false;
  }
  final text = label.trim().toUpperCase();
  final wanted = pattern.toUpperCase();
  return switch (RuleKind.of(rule.kind)) {
    RuleKind.equals => text == wanted,
    RuleKind.startsWith => text.startsWith(wanted),
    RuleKind.endsWith => text.endsWith(wanted),
    RuleKind.contains => text.contains(wanted),
    RuleKind.regex => _regex(pattern)?.hasMatch(label.trim()) ?? false,
  };
}

int _conditions(PayeeRuleRow r) =>
    (r.accountId != null ? 1 : 0) +
    (r.amountMin != null || r.amountMax != null ? 1 : 0);

/// Whether [a] says more about a line than [b]: more conditions first, as
/// they narrow a label down, then the kind that pins down more of it, then
/// the longer text.
bool _morePrecise(PayeeRuleRow a, PayeeRuleRow b) {
  final conditions = _conditions(a) - _conditions(b);
  if (conditions != 0) return conditions > 0;
  final kind = RuleKind.of(a.kind).precision - RuleKind.of(b.kind).precision;
  if (kind != 0) return kind > 0;
  return a.pattern.trim().length > b.pattern.trim().length;
}

/// The rule of [rules] that catches a bank line: when several do, the most
/// precise one.
PayeeRuleRow? ruleFor(
  String label,
  Iterable<PayeeRuleRow> rules, {
  int? amount,
  String? accountId,
}) {
  PayeeRuleRow? best;
  for (final r in rules) {
    if (!ruleMatches(r, label, amount: amount, accountId: accountId)) continue;
    if (best == null || _morePrecise(r, best)) best = r;
  }
  return best;
}

/// The payee of [payees] whose rules catch a bank line, by the most precise
/// of the rules of live payees.
PayeeRow? payeeFor(
  String label,
  Iterable<PayeeRow> payees,
  Iterable<PayeeRuleRow> rules, {
  int? amount,
  String? accountId,
}) {
  final live = {
    for (final p in payees)
      if (!p.deleted) p.id: p,
  };
  final rule = ruleFor(
    label,
    rules.where((r) => live.containsKey(r.payeeId)),
    amount: amount,
    accountId: accountId,
  );
  return rule == null ? null : live[rule.payeeId];
}
