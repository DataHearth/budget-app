part of 'ynab_screen.dart';

class _Title extends StatelessWidget {
  const _Title(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: context.colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// The large radio of the source cards and of the history choices.
class _Radio extends StatelessWidget {
  const _Radio(this.on);

  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: on ? c.accent : c.textTertiary, width: 2),
      ),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        curve: peculeCurve,
        scale: on ? 1 : 0,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// A check in a small green disc.
class _Tick extends StatelessWidget {
  const _Tick();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.okBackground, shape: BoxShape.circle),
      child: PcIcon(PcIcons.check, size: 14, color: c.ok),
    );
  }
}

/// Numbered instructions.
class _HowTo extends StatelessWidget {
  const _HowTo(this.label, this.items);

  final String label;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LabeledBlock(
      label,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final (i, text) in items.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ).amount,
                  ),
                ),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A quiet note on the background colour, with an icon.
class _Note extends StatelessWidget {
  const _Note(this.icon, this.text, {this.iconColor, this.outlined = false});

  final String icon;
  final String text;
  final Color? iconColor;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: outlined ? c.surface : c.background,
        border: outlined ? Border.all(color: c.line) : null,
        borderRadius: BorderRadius.circular(context.metrics.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: PcIcon(icon, size: 16, color: iconColor ?? c.textSecondary),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: outlined ? 13 : 12.5,
                height: 1.45,
                color: c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceStep extends StatelessWidget {
  const _SourceStep({
    required this.source,
    required this.files,
    required this.plan,
    required this.problem,
    required this.token,
    required this.tokenBusy,
    required this.plans,
    required this.planId,
    required this.apiProblem,
    required this.onSource,
    required this.onPick,
    required this.onDrop,
    required this.onToken,
    required this.onReadPlans,
    required this.onPlan,
  });

  final YnabSource source;
  final List<PickedStatement>? files;
  final YnabPlan? plan;
  final String? problem;
  final TextEditingController token;
  final bool tokenBusy;
  final List<YnabPlanSummary>? plans;
  final String? planId;
  final YnabApiProblem? apiProblem;
  final ValueChanged<YnabSource> onSource;
  final VoidCallback onPick;
  final VoidCallback onDrop;
  final VoidCallback onToken;
  final VoidCallback onReadPlans;
  final ValueChanged<String> onPlan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final api = source == YnabSource.api;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        _Title(l10n.ynabSourceTitle, l10n.ynabSourceText),
        Semantics(
          container: true,
          label: l10n.ynabSourceGroup,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final (key, title, text, icon) in [
                (
                  YnabSource.file,
                  l10n.ynabFileSource,
                  l10n.ynabFileSourceText,
                  PcIcons.note,
                ),
                (
                  YnabSource.api,
                  l10n.ynabApiSource,
                  l10n.ynabApiSourceText,
                  PcIcons.key,
                ),
              ])
                Tappable(
                  selected: key == source,
                  radius: m.radiusLarge,
                  onTap: () => onSource(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: key == source ? c.accentSoft : c.surface,
                      border: Border.all(
                        color: key == source ? c.accent : c.line,
                        width: key == source ? 1.5 : 1,
                      ),
                      borderRadius: BorderRadius.circular(m.radiusLarge),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        _Radio(key == source),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                text,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PcIcon(icon, color: c.textTertiary),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (api) _tokenPart(context) else _filePart(context),
        _Compare(api: api),
      ],
    );
  }

  Widget _filePart(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final picked = files;
    final plan = this.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (picked == null)
          Tappable(
            onTap: onPick,
            radius: m.radiusLarge,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.line, width: 1.5),
                borderRadius: BorderRadius.circular(m.radiusLarge),
              ),
              child: Column(
                spacing: 8,
                children: [
                  PcIcon(PcIcons.upload, size: 24, color: c.textTertiary),
                  Text(
                    l10n.ynabPickFile,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    l10n.ynabPickFileText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          LinedCard(
            large: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                child: Row(
                  spacing: 12,
                  children: [
                    PcIcon(PcIcons.note, color: c.accent),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 1,
                        children: [
                          Text(
                            picked.map((f) => f.name).join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ).amount,
                          ),
                          if (plan != null)
                            Text(
                              Ynab.filesFound(plan.files, plan.bytes),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconAction(
                      icon: const PcIcon(PcIcons.x),
                      label: l10n.ynabRemoveFile,
                      onTap: onDrop,
                    ),
                  ],
                ),
              ),
              if (plan != null) ...[
                for (final (label, value) in [
                  (
                    l10n.ynabPlan,
                    l10n.ynabPlanFound(plan.months, plan.categories.length),
                  ),
                  (
                    l10n.ynabRegister,
                    l10n.ynabRegisterFound(
                      plan.transactions.length,
                      plan.accounts.length,
                    ),
                  ),
                ])
                  Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        const _Tick(),
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            value,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (plan.format case final format?)
                  Container(
                    color: c.background,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                    child: Text(
                      Ynab.detected(
                        tabs: format.tabs,
                        decimalComma: format.decimalComma,
                        dates: ImportLabels.dateOrder(format.dateOrder),
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        if (problem case final problem?) WarnNote(problem),
        _HowTo(l10n.ynabHowFile, [
          l10n.ynabFileHow1,
          l10n.ynabFileHow2,
          l10n.ynabFileHow3,
        ]),
      ],
    );
  }

  Widget _tokenPart(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final plans = this.plans;
    final typed = token.text.trim().isNotEmpty;
    final chosen = plans?.where((p) => p.id == planId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.ynabToken,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                ),
              ),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    label: l10n.ynabTokenField,
                    child: TextField(
                      controller: token,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      onChanged: (_) => onToken(),
                      onSubmitted: (_) => onReadPlans(),
                      style: const TextStyle(fontSize: 14).amount,
                      decoration: fieldDecoration(
                        context,
                        hint: l10n.ynabTokenHint,
                      ),
                    ),
                  ),
                ),
                Tappable(
                  onTap: typed && !tokenBusy ? onReadPlans : null,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        if (tokenBusy) const SyncSpinner(),
                        Text(
                          tokenBusy
                              ? l10n.ynabReading
                              : plans != null
                              ? l10n.ynabReread
                              : l10n.ynabReadPlans,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: typed ? c.text : c.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (apiProblem case final problem?)
          WarnNote(switch (problem) {
            YnabApiProblem.token => l10n.ynabBadToken,
            YnabApiProblem.tooMany => l10n.ynabTooMany,
            YnabApiProblem.notFound => l10n.ynabNotFound,
            YnabApiProblem.unreachable => l10n.ynabUnreachable,
          }),
        if (plans != null && plans.isEmpty) WarnNote(l10n.ynabNoPlans),
        if (plans != null && plans.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  spacing: 10,
                  children: [
                    const _Tick(),
                    Expanded(
                      child: Text(
                        l10n.ynabPlansFound(plans.length),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text(
                      l10n.ynabPlanToTake,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    SelectBox(
                      width: double.infinity,
                      label: l10n.ynabPlanToTake,
                      value: chosen?.name ?? l10n.ynabToChoose,
                      onTap: () => showPicker<String>(
                        context,
                        title: l10n.ynabPlanToTake,
                        selected: planId ?? '',
                        options: [
                          for (final p in plans)
                            PickOption(
                              p.id,
                              p.name,
                              subtitle: switch (DateTime.tryParse(
                                p.modified ?? '',
                              )) {
                                final day? => l10n.ynabModified(
                                  dayMonthYear(day.toLocal()),
                                ),
                                null => null,
                              },
                            ),
                        ],
                        onPick: onPlan,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        _HowTo(l10n.ynabHowToken, [
          l10n.ynabApiHow1,
          l10n.ynabApiHow2,
          l10n.ynabApiHow3,
        ]),
        _Note(PcIcons.shield, l10n.ynabTokenNote),
      ],
    );
  }
}

/// What each source brings, the chosen one lit.
class _Compare extends StatelessWidget {
  const _Compare({required this.api});

  final bool api;

  /// 1 carried, 0 not in this source, 2 carried with a caveat.
  static List<(String, String?, int, int)> get _rows => [
    (l10n.ynabCompareAccounts, null, 1, 1),
    (l10n.ynabComparePayees, null, 1, 1),
    (l10n.ynabCompareCategories, null, 1, 1),
    (l10n.ynabCompareSplits, l10n.ynabCompareSplitsNote, 2, 2),
    (l10n.ynabCompareTypes, l10n.ynabCompareTypesNote, 0, 1),
    (l10n.ynabCompareHidden, l10n.ynabCompareHiddenNote, 0, 1),
    (l10n.commonGoals, null, 0, 1),
    (l10n.commonScheduledTransactions, null, 0, 1),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width < 600 ? 54.0 : 64.0;
    Widget head(String label, bool lit) => SizedBox(
      width: width,
      child: Text(
        label.toUpperCase(),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.77,
          color: lit ? c.accentText : c.textTertiary,
        ),
      ),
    );
    Widget mark(int value, bool lit, String source) => Semantics(
      label: l10n.ynabSourceMark(source, switch (value) {
        1 => l10n.ynabCarried,
        2 => l10n.ynabPartly,
        _ => l10n.ynabNotCarried,
      }),
      child: SizedBox(
        width: width,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: lit ? 1 : 0.4,
          child: Center(
            child: PcIcon(
              value == 0 ? PcIcons.minus : PcIcons.check,
              size: 16,
              color: switch (value) {
                1 => c.ok,
                2 => c.warn,
                _ => c.textTertiary,
              },
            ),
          ),
        ),
      ),
    );
    return LabeledBlock(
      l10n.ynabCompareTitle,
      Semantics(
        label: l10n.ynabCompareTable,
        container: true,
        child: LinedCard(
          large: true,
          children: [
            Container(
              color: c.background,
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.only(left: 14, right: 6),
              child: Row(
                children: [
                  Expanded(child: CapsLabel(l10n.ynabContent)),
                  head(l10n.commonFile, !api),
                  head(l10n.ynabTokenShort, api),
                ],
              ),
            ),
            for (final (label, note, file, token) in _rows)
              Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: const TextStyle(fontSize: 13.5)),
                          if (note != null && (file != 1 && !api))
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textTertiary,
                              ),
                            ),
                          if (note != null && api && token == 2)
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textTertiary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    mark(file, !api, l10n.commonFile),
                    mark(token, api, l10n.ynabTokenShort),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ContentStep extends StatelessWidget {
  const _ContentStep({
    required this.plan,
    required this.choices,
    required this.roomy,
    required this.banks,
    required this.targets,
    required this.onChoices,
    required this.onLink,
  });

  final YnabPlan plan;
  final YnabChoices choices;

  /// Wide enough for an account on one line.
  final bool roomy;

  /// The bank accounts the budget is connected to already.
  final List<(BankLinkRow, BankConnectionRow)> banks;

  /// The account of the plan each of them will lead to, by link id.
  final Map<String, String?> targets;
  final ValueChanged<YnabChoices> onChoices;
  final void Function(String link, String? account) onLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final api = plan.source == YnabSource.api;
    final kept = plan.accounts.where((a) => !choices.off.contains(a.id));
    final categories = plan.categories
        .where((c) => choices.hidden || !c.hidden)
        .length;
    final counts = <String, int>{};
    for (final t in plan.transactions) {
      counts[t.accountId] = (counts[t.accountId] ?? 0) + 1;
    }
    final tiles = [
      (plan.accounts.length, l10n.ynabAccountWord(plan.accounts.length)),
      (categories, l10n.ynabCategoryWord(categories)),
      (
        plan.transactions.length,
        l10n.ynabOperationWord(plan.transactions.length),
      ),
      (plan.months, l10n.ynabMonthWord(plan.months)),
    ];
    Widget tile((int, String) t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text.rich(
            amountSpan(thousands(t.$1)),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ).amount,
          ),
          Text(t.$2, style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        _Title(
          l10n.ynabContentTitle,
          api ? l10n.ynabContentFromPlan(plan.name) : l10n.ynabContentFromFile,
        ),
        if (roomy)
          Row(
            spacing: 10,
            children: [for (final t in tiles) Expanded(child: tile(t))],
          )
        else
          Column(
            spacing: 10,
            children: [
              for (final pair in [tiles.sublist(0, 2), tiles.sublist(2)])
                Row(
                  spacing: 10,
                  children: [for (final t in pair) Expanded(child: tile(t))],
                ),
            ],
          ),
        LabeledBlock(
          l10n.commonAccounts,
          aside: l10n.ynabAccountsKept(kept.length, plan.accounts.length),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              LinedCard(
                large: true,
                children: [
                  for (final a in plan.accounts)
                    _AccountRow(
                      account: a,
                      on: !choices.off.contains(a.id),
                      type: choices.types[a.id] ?? a.type,
                      operations: counts[a.id] ?? 0,
                      roomy: roomy,
                      onToggle: () => onChoices(
                        choices.copyWith(
                          off: choices.off.contains(a.id)
                              ? ({...choices.off}..remove(a.id))
                              : {...choices.off, a.id},
                        ),
                      ),
                      onType: (type) => onChoices(
                        choices.copyWith(types: {...choices.types, a.id: type}),
                      ),
                    ),
                ],
              ),
              if (!api)
                Text(
                  l10n.ynabTypeNote,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: c.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        if (banks.isNotEmpty)
          LabeledBlock(
            l10n.ynabBanks,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                LinedCard(
                  large: true,
                  children: [
                    for (final (link, connection) in banks)
                      _BankRow(
                        link: link,
                        connection: connection,
                        accounts: [
                          for (final a in kept)
                            if (!a.closed) a,
                        ],
                        targets: targets,
                        roomy: roomy,
                        onLink: (account) => onLink(link.id, account),
                      ),
                  ],
                ),
                Text(
                  l10n.ynabBanksText,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        LabeledBlock(
          l10n.commonCategories,
          aside: l10n.ynabCategoriesHint(plan.groups.length, categories),
          LinedCard(
            large: true,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in plan.groups)
                      Container(
                        constraints: const BoxConstraints(minHeight: 30),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: c.background,
                          border: Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            Text(
                              g.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${plan.categories.where((x) => x.groupId == g.id && (choices.hidden || !x.hidden)).length}',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textTertiary,
                              ).amount,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              for (final (from, to) in [
                ('Inflow: Ready to Assign', l10n.commonLeftToAssign),
                if (plan.cardCategories.isNotEmpty)
                  ('Credit Card Payments', l10n.ynabCardPaymentsTo),
              ])
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        from,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.textSecondary,
                        ).amount,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: PcIcon(
                              PcIcons.chevR,
                              size: 14,
                              color: c.textTertiary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              to,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (plan.hiddenCategories > 0)
                Semantics(
                  toggled: choices.hidden,
                  label: l10n.ynabTakeHidden(plan.hiddenCategories),
                  child: Tappable(
                    onTap: () =>
                        onChoices(choices.copyWith(hidden: !choices.hidden)),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 1,
                                children: [
                                  Text(
                                    l10n.ynabTakeHidden(plan.hiddenCategories),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    l10n.ynabHiddenText(plan.hiddenCategories),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SwitchTrack(choices.hidden),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        LabeledBlock(
          l10n.ynabWords,
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (a, b) in Ynab.wordPairs)
                Container(
                  constraints: const BoxConstraints(minHeight: 30),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(context.metrics.radius),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Text(
                        a,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.textSecondary,
                        ).amount,
                      ),
                      PcIcon(PcIcons.chevR, size: 14, color: c.textTertiary),
                      Flexible(
                        child: Text(
                          b,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A bank account and the account taken over it will lead to.
class _BankRow extends StatelessWidget {
  const _BankRow({
    required this.link,
    required this.connection,
    required this.accounts,
    required this.targets,
    required this.roomy,
    required this.onLink,
  });

  final BankLinkRow link;
  final BankConnectionRow connection;
  final List<YnabAccount> accounts;
  final Map<String, String?> targets;
  final bool roomy;
  final ValueChanged<String?> onLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final target = targets[link.id];
    final taken = {
      for (final MapEntry(:key, :value) in targets.entries)
        if (key != link.id) value,
    };
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 1,
      children: [
        Text(
          link.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        Text(
          [connection.bank, ?link.iban].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: c.textSecondary).amount,
        ),
      ],
    );
    final select = SelectBox(
      width: roomy ? 220 : double.infinity,
      fontSize: roomy ? 13 : 13.5,
      label: l10n.bankDestination(link.name),
      value:
          accounts.where((a) => a.id == target).firstOrNull?.name ??
          l10n.ynabLinkLater,
      muted: target == null,
      onTap: () => showPicker<String?>(
        context,
        title: l10n.bankDestination(link.name),
        selected: target,
        options: [
          for (final a in accounts)
            if (!taken.contains(a.id))
              PickOption(a.id, a.name, amount: a.balance),
          PickOption(null, l10n.ynabLinkLater),
        ],
        onPick: onLink,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: roomy
          ? Row(
              spacing: 12,
              children: [
                Expanded(child: main),
                select,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [main, select],
            ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.account,
    required this.on,
    required this.type,
    required this.operations,
    required this.roomy,
    required this.onToggle,
    required this.onType,
  });

  final YnabAccount account;
  final bool on;
  final String type;
  final int operations;
  final bool roomy;
  final VoidCallback onToggle;
  final ValueChanged<String> onType;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tracking = kindOfType(type) == 'tracking';
    final tag = account.closed
        ? l10n.ynabClosed
        : tracking
        ? l10n.commonTracking
        : null;
    final toggle = Semantics(
      toggled: on,
      label: l10n.ynabTake(account.name),
      child: Tappable(
        onTap: onToggle,
        radius: 13,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: SwitchTrack(on),
        ),
      ),
    );
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 1,
      children: [
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                account.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (tag != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        Text(
          Ynab.accountSub(operations, tracking: tracking),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: c.textSecondary),
        ),
      ],
    );
    final select = SelectBox(
      width: roomy ? 176 : double.infinity,
      fontSize: roomy ? 13 : 13.5,
      label: l10n.ynabTypeOf(account.name),
      value: accountTypeLabel(type),
      onTap: () => showPicker<String>(
        context,
        title: l10n.ynabTypeOf(account.name),
        selected: type,
        options: [
          for (final (t, _) in accountTypes) PickOption(t, accountTypeLabel(t)),
        ],
        onPick: onType,
      ),
    );
    final balance = Amount(
      account.balance,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        color: account.balance < 0 ? c.bad : c.text,
      ),
    );
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: on ? 1 : 0.5,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: roomy
            ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
            : const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: roomy
            ? Row(
                spacing: 12,
                children: [
                  toggle,
                  Expanded(child: main),
                  select,
                  SizedBox(
                    width: 104,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: balance,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Row(
                    spacing: 12,
                    children: [
                      toggle,
                      Expanded(child: main),
                      balance,
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 56),
                    child: select,
                  ),
                ],
              ),
      ),
    );
  }
}

class _CheckStep extends StatelessWidget {
  const _CheckStep({
    required this.plan,
    required this.choices,
    required this.budget,
    required this.check,
    required this.today,
    required this.roomy,
    required this.narrow,
    required this.name,
    required this.replaces,
    required this.failed,
    required this.onName,
    required this.onChoices,
    required this.onUseToken,
  });

  final YnabPlan plan;
  final YnabChoices choices;
  final BudgetData budget;
  final _Check check;
  final DateTime today;

  /// Wide enough for the larger columns of amounts.
  final bool roomy;

  /// Too narrow for a name beside its amounts.
  final bool narrow;
  final TextEditingController name;
  final bool replaces;
  final bool failed;
  final VoidCallback onName;
  final ValueChanged<YnabChoices> onChoices;
  final VoidCallback onUseToken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final phone = MediaQuery.sizeOf(context).width < 600;
    final api = plan.source == YnabSource.api;
    final first = _firstMonth(plan) ?? Month.of(today);
    final ranges = [
      (
        YnabRange.all,
        l10n.ynabAllHistory,
        l10n.ynabAllHistoryText(
          first.monthsUntil(Month.of(today)) + 1,
          '${monthName(first)} ${first.year}',
        ),
      ),
      (YnabRange.year, l10n.ynabSinceYear(today.year), l10n.ynabSinceYearText),
      (YnabRange.balances, l10n.ynabBalancesOnly, l10n.ynabBalancesOnlyText),
    ];
    final amountWidth = roomy ? 120.0 : 86.0;
    final amountStyle = TextStyle(fontSize: roomy ? 13.5 : 12.5);
    Widget mark(bool same) => Semantics(
      label: same ? l10n.ynabSame : l10n.ynabDiffer,
      child: Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: same ? c.okBackground : c.warnBackground,
          shape: BoxShape.circle,
        ),
        child: PcIcon(
          same ? PcIcons.check : PcIcons.x,
          size: 14,
          color: same ? c.ok : c.warn,
        ),
      ),
    );
    Widget row(String label, int? ynab, int pecule, {bool bold = false}) {
      final name = Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          height: 1.25,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      );
      final figures = [
        SizedBox(
          width: amountWidth,
          child: Align(
            alignment: Alignment.centerRight,
            child: ynab == null
                ? Text(
                    l10n.ynabNotGiven,
                    style: amountStyle.copyWith(color: c.textTertiary),
                  )
                : Amount(ynab, style: amountStyle),
          ),
        ),
        SizedBox(
          width: amountWidth,
          child: Align(
            alignment: Alignment.centerRight,
            child: Amount(pecule, style: amountStyle),
          ),
        ),
        if (ynab == null) const SizedBox(width: 20) else mark(ynab == pecule),
      ];
      return Container(
        color: bold ? c.background : null,
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  name,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 8,
                    children: figures,
                  ),
                ],
              )
            : Row(
                spacing: 8,
                children: [
                  Expanded(child: name),
                  ...figures,
                ],
              ),
      );
    }

    final matched = check.differ == 0;
    final toAssignOff =
        check.ynabToAssign != null && check.ynabToAssign != check.toAssign;
    final changed =
        choices.off.isNotEmpty ||
        (!choices.hidden && plan.hiddenCategories > 0);
    final nameMissing = name.text.trim().isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        _Title(l10n.ynabCheckTitle, l10n.ynabCheckText),
        LabeledBlock(
          l10n.ynabHistory,
          LinedCard(
            large: true,
            children: [
              for (final (range, title, text) in ranges)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: range == choices.range,
                  child: Tappable(
                    radius: 0,
                    onTap: () => onChoices(choices.copyWith(range: range)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      color: range == choices.range ? c.accentSoft : null,
                      constraints: const BoxConstraints(minHeight: 60),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        spacing: 12,
                        children: [
                          _Radio(range == choices.range),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 1,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text.rich(
                            amountSpan(
                              l10n.ynabOperationsShort(
                                _countFrom(
                                  plan,
                                  choices.copyWith(range: range),
                                  today,
                                ),
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                            ).amount,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            ExcludeSemantics(child: CapsLabel(l10n.commonBudgetName)),
            Semantics(
              label: l10n.commonBudgetName,
              child: TextField(
                controller: name,
                onChanged: (_) => onName(),
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                style: TextStyle(fontSize: phone ? 15 : 14),
                decoration: fieldDecoration(context).copyWith(
                  errorText: nameMissing ? l10n.ynabNameMissing : null,
                ),
              ),
            ),
            Text(
              l10n.ynabNameNote,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: c.textTertiary,
              ),
            ),
          ],
        ),
        if (replaces) _Note(PcIcons.undo, l10n.ynabReplaceNote),
        LabeledBlock(
          l10n.ynabBalanceCheck,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (matched)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.okBackground,
                    borderRadius: BorderRadius.circular(m.radius),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      PcIcon(PcIcons.check, size: 16, color: c.ok),
                      Expanded(
                        child: Text(
                          Ynab.allMatch(
                            check.accounts.length,
                            toAssign: check.ynabToAssign != null,
                          ),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.ok,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                WarnNote(l10n.ynabMismatch(check.differ)),
              Semantics(
                label: l10n.ynabBalanceTable,
                container: true,
                child: LinedCard(
                  large: true,
                  children: [
                    Container(
                      color: c.background,
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: narrow
                                ? const SizedBox()
                                : CapsLabel(l10n.commonAccount),
                          ),
                          for (final label in ['YNAB', appName])
                            SizedBox(
                              width: amountWidth,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: CapsLabel(label),
                              ),
                            ),
                          const SizedBox(width: 20),
                        ],
                      ),
                    ),
                    for (final (label, ynab, pecule) in check.accounts)
                      row(label, ynab, pecule),
                    row(
                      l10n.commonLeftToAssign,
                      check.ynabToAssign,
                      check.toAssign,
                      bold: true,
                    ),
                  ],
                ),
              ),
              for (final note in [
                if (check.ynabToAssign == null) l10n.ynabToAssignNotGiven,
                if (toAssignOff && plan.cardCategories.isNotEmpty)
                  l10n.ynabToAssignCards,
                if (toAssignOff && changed) l10n.ynabToAssignChoices,
              ])
                Text(
                  note,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: c.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        if (!api)
          LabeledBlock(
            l10n.ynabTodo,
            _Todo(
              items: [
                (PcIcons.target, l10n.commonGoals, l10n.ynabTodoGoalsText),
                (
                  PcIcons.repeat,
                  l10n.commonScheduledTransactions,
                  l10n.ynabTodoScheduledText,
                ),
              ],
              onUseToken: onUseToken,
            ),
          )
        else if (plan.skippedGoals.isNotEmpty ||
            plan.skippedScheduled.isNotEmpty)
          LabeledBlock(
            l10n.ynabTodo,
            _Todo(
              items: [
                if (plan.skippedGoals.isNotEmpty)
                  (
                    PcIcons.target,
                    l10n.ynabSkippedGoals(plan.skippedGoals.length),
                    Ynab.skippedGoalsText(plan.skippedGoals),
                  ),
                if (plan.skippedScheduled.isNotEmpty)
                  (
                    PcIcons.repeat,
                    l10n.ynabSkippedScheduled(plan.skippedScheduled.length),
                    Ynab.skippedScheduledText(plan.skippedScheduled),
                  ),
              ],
            ),
          )
        else
          _Note(
            PcIcons.check,
            l10n.ynabAllIn(plan.goals, plan.scheduled.length),
            iconColor: c.ok,
            outlined: true,
          ),
        if (failed) WarnNote(l10n.ynabFailed),
      ],
    );
  }
}

class _Todo extends StatelessWidget {
  const _Todo({required this.items, this.onUseToken});

  final List<(String, String, String)> items;
  final VoidCallback? onUseToken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LinedCard(
      large: true,
      border: false,
      color: c.warnBackground,
      children: [
        for (final (icon, title, text) in items)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: PcIcon(icon, size: 16, color: c.warn),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (onUseToken != null)
          Tappable(
            radius: 0,
            onTap: onUseToken,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 8,
                children: [
                  PcIcon(PcIcons.key, size: 16, color: c.accentText),
                  Expanded(
                    child: Text(
                      l10n.ynabUseToken,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                  PcIcon(PcIcons.chevR, size: 16, color: c.accentText),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DoneStep extends StatelessWidget {
  const _DoneStep({
    required this.done,
    required this.extras,
    required this.onOpenBudget,
    required this.onOpenBank,
    required this.onOpenDevices,
  });

  final _Done done;

  /// Goals and scheduled transactions, when the token brought them.
  final (int, int)? extras;
  final VoidCallback onOpenBudget;
  final VoidCallback? onOpenBank;
  final VoidCallback? onOpenDevices;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = MediaQuery.sizeOf(context).width < 600;
    final extras = this.extras;
    return Padding(
      padding: EdgeInsets.only(top: phone ? 40 : 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.okBackground,
                    shape: BoxShape.circle,
                  ),
                  child: PcIcon(PcIcons.check, size: 24, color: c.ok),
                ),
              ),
              Semantics(
                header: true,
                child: Text(
                  l10n.ynabDoneTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                done.match ? l10n.ynabDoneMatch : l10n.ynabDoneText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              LinedCard(
                large: true,
                children: [
                  for (final (label, value) in [
                    (l10n.commonAccounts, thousands(done.accounts)),
                    (l10n.commonCategories, thousands(done.categories)),
                    (
                      l10n.commonTransactions,
                      done.operations == 0
                          ? l10n.ynabOpeningsOnly
                          : thousands(done.operations),
                    ),
                    if (extras != null)
                      (l10n.ynabDoneExtras, '${extras.$1} · ${extras.$2}'),
                    if (done.linked case final linked?)
                      (l10n.bankLinked, thousands(linked)),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                          Expanded(
                            child: Text.rich(
                              amountSpan(value),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ).amount,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              PrimaryButton(label: l10n.ynabOpenBudget, onTap: onOpenBudget),
              if (onOpenBank != null)
                Tappable(
                  onTap: onOpenBank,
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: context.metrics.controlHeight + 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(
                        context.metrics.radius,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        const PcIcon(PcIcons.sync, size: 16),
                        Text(
                          done.linked == null
                              ? l10n.ynabOpenBank
                              : l10n.commonBankSync,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (onOpenDevices != null)
                Tappable(
                  onTap: onOpenDevices,
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    child: Text(
                      l10n.ynabOpenDevices,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
