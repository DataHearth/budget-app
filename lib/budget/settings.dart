import '../core/money.dart';
import '../core/month.dart';
import '../data/database.dart';

/// Keys of the budget settings every device shares.
abstract final class SettingKey {
  static const name = 'name';
  static const currency = 'currency';
  static const numbers = 'number_format';
  static const weekStart = 'week_start';
  static const monthStart = 'month_start';

  /// The name the user gave the marker of [color].
  static String flagName(String color) => 'flag_$color';
}

/// The colours a transaction can be marked with, in the order they are
/// offered.
const flagColors = ['red', 'orange', 'green', 'blue', 'teal', 'grey'];

/// The names the user gave the markers, by colour; an unnamed one is left
/// out.
Map<String, String> flagNames(List<SettingRow> rows) => {
  for (final color in flagColors)
    if (rows
            .where((r) => r.id == SettingKey.flagName(color))
            .firstOrNull
            ?.value
            ?.trim()
        case final name? when name.isNotEmpty)
      color: name,
};

enum WeekStart {
  monday(DateTime.monday),
  sunday(DateTime.sunday);

  const WeekStart(this.weekday);

  final int weekday;
}

/// What the day a budget month starts on stands for. [payday] and [other]
/// count the same way; the choice is kept to show it back as it was made.
enum MonthStartKind { first, payday, other }

typedef MonthStart = ({MonthStartKind kind, int day});

const firstOfMonth = (kind: MonthStartKind.first, day: 1);

/// How [start] is stored: `payday:25`, `other:10`; null on the 1st, the
/// default.
String? monthStartValue(MonthStart start) =>
    start.kind == MonthStartKind.first || start.day <= 1
    ? null
    : '${start.kind.name}:${start.day}';

MonthStart _monthStart(String? value) {
  final parts = value?.split(':') ?? const <String>[];
  if (parts.length != 2) return firstOfMonth;
  final known = MonthStartKind.values
      .where((k) => k.name == parts[0])
      .firstOrNull;
  final parsed = int.tryParse(parts[1]);
  if (known == null ||
      known == MonthStartKind.first ||
      parsed == null ||
      parsed < 2 ||
      parsed > lastMonthStart) {
    return firstOfMonth;
  }
  return (kind: known, day: parsed);
}

typedef BudgetSettings = ({
  String? name,
  MoneyFormat format,
  WeekStart weekStart,
  MonthStart monthStart,
});

/// What the settings of [rows] say, defaults filled in.
BudgetSettings readSettings(List<SettingRow> rows) {
  final values = {for (final r in rows) r.id: r.value};
  T pick<T extends Enum>(List<T> all, String key, T fallback) =>
      all.where((e) => e.name == values[key]).firstOrNull ?? fallback;
  final name = values[SettingKey.name]?.trim() ?? '';
  return (
    name: name.isEmpty ? null : name,
    format: (
      currency: pick(Currency.values, SettingKey.currency, Currency.eur),
      style: pick(NumberStyle.values, SettingKey.numbers, NumberStyle.french),
    ),
    weekStart: pick(WeekStart.values, SettingKey.weekStart, WeekStart.monday),
    monthStart: _monthStart(values[SettingKey.monthStart]),
  );
}
