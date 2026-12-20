import '../data/database.dart';

/// The rule of [payees] that catches a bank line labelled [label]: the one
/// whose text the label contains, whatever the case. When several do, the
/// longest text wins, being the most precise.
PayeeRow? ruleFor(String label, Iterable<PayeeRow> payees) {
  final upper = label.toUpperCase();
  PayeeRow? best;
  var length = 0;
  for (final p in payees) {
    final text = p.labelContains?.trim() ?? '';
    if (p.deleted || text.isEmpty || text.length <= length) continue;
    if (upper.contains(text.toUpperCase())) {
      best = p;
      length = text.length;
    }
  }
  return best;
}
