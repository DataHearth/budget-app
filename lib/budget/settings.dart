import '../core/money.dart';
import '../data/database.dart';

/// Keys of the budget settings every device shares.
abstract final class SettingKey {
  static const name = 'name';
  static const currency = 'currency';
  static const numbers = 'number_format';
}

/// What the settings of [rows] say, defaults filled in.
({String? name, MoneyFormat format}) readSettings(List<SettingRow> rows) {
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
  );
}
