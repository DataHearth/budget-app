import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../budget/budget_math.dart';
import '../core/month.dart';
import '../data/budget_repository.dart';
import '../data/database.dart';
import '../data/journal.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = FutureProvider<BudgetRepository>((ref) async {
  final db = ref.watch(databaseProvider);
  return BudgetRepository(db, await Journal.open(db));
});

final budgetDataProvider = StreamProvider<BudgetData>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield* repo.watch();
});

/// Overridden in tests; the app starts on the month of the device's clock.
final todayProvider = Provider<DateTime>((ref) => DateTime.now());

class MonthNotifier extends Notifier<Month> {
  @override
  Month build() => Month.of(ref.watch(todayProvider));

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

final hideAmountsProvider = NotifierProvider<Toggle, bool>(Toggle.new);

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
