import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../budget/budget_math.dart';
import '../core/month.dart';
import '../data/budget_repository.dart';
import '../data/database.dart';
import '../data/device_database.dart';
import '../data/journal.dart';
import 'preferences.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

final deviceDatabaseProvider = Provider<DeviceDatabase>((ref) {
  final db = DeviceDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = FutureProvider<BudgetRepository>((ref) async {
  final db = ref.watch(databaseProvider);
  final repo = BudgetRepository(db, await Journal.open(db));
  await repo.clearOpenings();
  await repo.moveRules();
  return repo;
});

final budgetDataProvider = StreamProvider<BudgetData>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield* repo.watch();
});

/// The device's clock. Overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Read once, then cached: the app starts on the month of the device's
/// clock. The shell invalidates it when the app comes back to the front on
/// another day.
final todayProvider = Provider<DateTime>((ref) => ref.watch(clockProvider)());

/// The day of the calendar month budget months start on; the 1st until the
/// budget is read.
final monthStartProvider = Provider<int>(
  (ref) => ref.watch(
    budgetDataProvider.select(
      (data) => data.value == null ? 1 : monthStartDay(data.value!),
    ),
  ),
);

/// The budget month of today.
final currentMonthProvider = Provider<Month>(
  (ref) =>
      budgetMonthOf(ref.watch(todayProvider), ref.watch(monthStartProvider)),
);

class MonthNotifier extends Notifier<Month> {
  @override
  Month build() => ref.watch(currentMonthProvider);

  void show(Month month) => state = month;
}

final monthProvider = NotifierProvider<MonthNotifier, Month>(MonthNotifier.new);

final budgetMonthProvider = Provider<AsyncValue<BudgetMonth>>((ref) {
  final month = ref.watch(monthProvider);
  return ref
      .watch(budgetDataProvider)
      .whenData((data) => computeBudget(data, month));
});

/// How many bank lines wait for a review.
final reviewCountProvider = Provider<int>((ref) {
  final data = ref.watch(budgetDataProvider).value;
  return data == null ? 0 : awaitingReview(data).length;
});

final accountAttentionProvider = Provider<Map<String, Attention>>((ref) {
  final data = ref.watch(budgetDataProvider).value;
  return data == null ? const {} : accountAttention(data);
});

class Toggle extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Starts as the device's preference says, once it is read.
class HideAmounts extends Toggle {
  @override
  bool build() => ref.read(preferencesProvider).value?.hideAmounts ?? false;
}

final hideAmountsProvider = NotifierProvider<Toggle, bool>(HideAmounts.new);

enum BudgetFilter { all, under, over, withBalance }

class FilterNotifier extends Notifier<BudgetFilter> {
  @override
  BudgetFilter build() => BudgetFilter.all;

  void pick(BudgetFilter filter) => state = filter;
}

final budgetFilterProvider = NotifierProvider<FilterNotifier, BudgetFilter>(
  FilterNotifier.new,
);

/// The category shown in the inspector of the wide layout.
class SelectionNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void pick(String? categoryId) => state = categoryId;
}

final selectedCategoryProvider = NotifierProvider<SelectionNotifier, String?>(
  SelectionNotifier.new,
);

/// Recomputed after every write, since any of them can change what undo
/// would revert.
final undoableProvider = FutureProvider<String?>((ref) async {
  ref.watch(budgetDataProvider);
  return (await ref.watch(repositoryProvider.future)).undoable();
});

/// Read once at launch: the setup itself writes to the budget, so a live
/// value would close it before its last step.
final needsSetupProvider = FutureProvider<bool>((ref) async {
  return (await ref.watch(repositoryProvider.future)).needsSetup();
});

/// The moves of money of the month shown, latest first. Recomputed after
/// every write, like [undoableProvider].
final movesProvider = FutureProvider<List<MoneyMove>>((ref) async {
  ref.watch(budgetDataProvider);
  final month = ref.watch(monthProvider);
  return (await ref.watch(repositoryProvider.future)).moves(month);
});
