import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/budget_repository.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

Future<void> showMoves(BuildContext context) {
  return showPanel(context, (_) => const MovesPanel());
}

/// The moves of money of the month shown, each of which can be given back
/// on its own.
class MovesPanel extends ConsumerWidget {
  const MovesPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final month = ref.watch(monthProvider);
    final moves = ref.watch(movesProvider).value ?? const <MoneyMove>[];
    final names = {
      for (final category
          in ref.watch(budgetDataProvider).value?.categories ?? const [])
        category.id: category.name,
    };
    String name(String? id) =>
        id == null ? BudgetLabels.toAssign : names[id] ?? '';
    final now = ref.watch(clockProvider)();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: BudgetLabels.movesTool, subtitle: monthTitle(month)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (moves.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      BudgetLabels.noMoves,
                      style: TextStyle(fontSize: 14, color: c.textSecondary),
                    ),
                  ),
                for (final move in moves)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              for (final (label, side) in [
                                (BudgetLabels.from, move.from),
                                (BudgetLabels.to, move.to),
                              ])
                                Row(
                                  spacing: 6,
                                  children: [
                                    SizedBox(
                                      width: 46,
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: c.textTertiary,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        name(side),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  BudgetLabels.movedAt(move.at, now),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 6,
                          children: [
                            Amount(
                              move.amount,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Tappable(
                              onTap: () async {
                                final repo = await ref.read(
                                  repositoryProvider.future,
                                );
                                await repo.revertMove(move);
                              },
                              semanticLabel: BudgetLabels.undoMove(
                                move.amount,
                                name(move.to),
                              ),
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: context.metrics.controlHeight,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: c.line),
                                  borderRadius: BorderRadius.circular(
                                    context.metrics.radius,
                                  ),
                                ),
                                child: ExcludeSemantics(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 6,
                                    children: [
                                      PcIcon(
                                        PcIcons.undo,
                                        size: 16,
                                        color: c.accentText,
                                      ),
                                      Text(
                                        BudgetLabels.cancel,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: c.accentText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: PrimaryButton(
            label: BudgetLabels.done,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
