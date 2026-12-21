part of 'ynab_screen.dart';

const _dateOrderNames = {
  DateOrder.dayFirst: Ynab.dayFirst,
  DateOrder.monthFirst: Ynab.monthFirst,
  DateOrder.yearFirst: Ynab.yearFirst,
};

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
        const _Title(Ynab.sourceTitle, Ynab.sourceText),
        Semantics(
          container: true,
          label: Ynab.sourceGroup,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final (key, title, text, icon) in const [
                (
                  YnabSource.file,
                  Ynab.fileSource,
                  Ynab.fileSourceText,
                  PcIcons.note,
                ),
                (
                  YnabSource.api,
                  Ynab.apiSource,
                  Ynab.apiSourceText,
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
                  const Text(
                    Ynab.pickFile,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    Ynab.pickFileText,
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
                      label: Ynab.removeFile,
                      onTap: onDrop,
                    ),
                  ],
                ),
              ),
              if (plan != null) ...[
                for (final (label, value) in [
                  (
                    Ynab.plan,
                    Ynab.planFound(plan.months, plan.categories.length),
                  ),
                  (
                    Ynab.register,
                    Ynab.registerFound(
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
                        dates: _dateOrderNames[format.dateOrder]!,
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
        const _HowTo(Ynab.howFile, Ynab.fileHow),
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
                Ynab.token,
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
                    label: Ynab.tokenField,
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
                        hint: Ynab.tokenHint,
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
                              ? Ynab.reading
                              : plans != null
                              ? Ynab.reread
                              : Ynab.readPlans,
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
            YnabApiProblem.token => Ynab.badToken,
            YnabApiProblem.tooMany => Ynab.tooMany,
            YnabApiProblem.notFound => Ynab.notFound,
            YnabApiProblem.unreachable => Ynab.unreachable,
          }),
        if (plans != null && plans.isEmpty) const WarnNote(Ynab.noPlans),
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
                        Ynab.plansFound(plans.length),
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
                      Ynab.planToTake,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    SelectBox(
                      width: double.infinity,
                      label: Ynab.planToTake,
                      value: chosen?.name ?? Ynab.toChoose,
                      onTap: () => showPicker<String>(
                        context,
                        title: Ynab.planToTake,
                        selected: planId ?? '',
                        options: [
                          for (final p in plans)
                            PickOption(
                              p.id,
                              p.name,
                              subtitle: switch (DateTime.tryParse(
                                p.modified ?? '',
                              )) {
                                final day? => Ynab.modified(day.toLocal()),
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
        const _HowTo(Ynab.howToken, Ynab.apiHow),
        const _Note(PcIcons.shield, Ynab.tokenNote),
      ],
    );
  }
}

/// What each source brings, the chosen one lit.
class _Compare extends StatelessWidget {
  const _Compare({required this.api});

  final bool api;

  /// 1 carried, 0 not in this source, 2 carried with a caveat.
  static const _rows = [
    (Ynab.compareAccounts, null, 1, 1),
    (Ynab.comparePayees, null, 1, 1),
    (Ynab.compareCategories, null, 1, 1),
    (Ynab.compareSplits, Ynab.compareSplitsNote, 2, 2),
    (Ynab.compareTypes, Ynab.compareTypesNote, 0, 1),
    (Ynab.compareHidden, Ynab.compareHiddenNote, 0, 1),
    (Ynab.compareGoals, null, 0, 1),
    (Ynab.compareScheduled, null, 0, 1),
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
      label:
          '$source\u00A0: ${switch (value) {
            1 => Ynab.carried,
            2 => Ynab.partly,
            _ => Ynab.notCarried,
          }}',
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
      Ynab.compareTitle,
      Semantics(
        label: Ynab.compareTable,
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
                  const Expanded(child: CapsLabel(Ynab.content)),
                  head(Ynab.file, !api),
                  head(Ynab.tokenShort, api),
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
                    mark(file, !api, Ynab.file),
                    mark(token, api, Ynab.tokenShort),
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
    required this.onChoices,
  });

  final YnabPlan plan;
  final YnabChoices choices;

  /// Wide enough for an account on one line.
  final bool roomy;
  final ValueChanged<YnabChoices> onChoices;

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
      (plan.accounts.length, Ynab.tileAccounts),
      (categories, Ynab.tileCategories),
      (plan.transactions.length, Ynab.tileOperations),
      (plan.months, Ynab.tileMonths),
    ];
    Widget tile((int, (String, String)) t) => Container(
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
          Text(
            t.$1 > 1 ? t.$2.$2 : t.$2.$1,
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        _Title(
          Ynab.contentTitle,
          api ? Ynab.contentFromPlan(plan.name) : Ynab.contentFromFile,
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
          Ynab.accounts,
          aside: Ynab.accountsKept(kept.length, plan.accounts.length),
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
                  Ynab.typeNote,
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
          Ynab.categories,
          aside: Ynab.categoriesHint(plan.groups.length, categories),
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
                (Ynab.readyToAssign, Ynab.toAssign),
                if (plan.cardCategories.isNotEmpty)
                  (Ynab.cardPayments, Ynab.cardPaymentsTo),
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
                  label: Ynab.takeHidden(plan.hiddenCategories),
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
                                    Ynab.takeHidden(plan.hiddenCategories),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    Ynab.hiddenText(plan.hiddenCategories),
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
          Ynab.words,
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
                      Text(
                        b,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
        ? Ynab.closed
        : tracking
        ? Ynab.tracking
        : null;
    final toggle = Semantics(
      toggled: on,
      label: Ynab.take(account.name),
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
      label: Ynab.typeOf(account.name),
      value: type,
      onTap: () => showPicker<String>(
        context,
        title: Ynab.typeOf(account.name),
        selected: type,
        options: [for (final (t, _) in accountTypes) PickOption(t, t)],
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
        Ynab.allHistory,
        Ynab.allHistoryText(
          first.monthsUntil(Month.of(today)) + 1,
          '${monthName(first)} ${first.year}',
        ),
      ),
      (YnabRange.year, Ynab.sinceYear(today.year), Ynab.sinceYearText),
      (YnabRange.balances, Ynab.balancesOnly, Ynab.balancesOnlyText),
    ];
    final amountWidth = roomy ? 120.0 : 86.0;
    final amountStyle = TextStyle(fontSize: roomy ? 13.5 : 12.5);
    Widget mark(bool same) => Semantics(
      label: same ? Ynab.same : Ynab.differ,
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
                    Ynab.notGiven,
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
        const _Title(Ynab.checkTitle, Ynab.checkText),
        LabeledBlock(
          Ynab.history,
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
                              Ynab.operationsShort(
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
            const ExcludeSemantics(child: CapsLabel(Ynab.name)),
            Semantics(
              label: Ynab.name,
              child: TextField(
                controller: name,
                onChanged: (_) => onName(),
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                style: TextStyle(fontSize: phone ? 15 : 14),
                decoration: fieldDecoration(context)
                    .copyWith(errorText: nameMissing ? Ynab.nameMissing : null),
              ),
            ),
            Text(
              Ynab.nameNote,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: c.textTertiary,
              ),
            ),
          ],
        ),
        if (replaces) const _Note(PcIcons.undo, Ynab.replaceNote),
        LabeledBlock(
          Ynab.balanceCheck,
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
                WarnNote(Ynab.mismatch(check.differ)),
              Semantics(
                label: Ynab.balanceTable,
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
                                : const CapsLabel(Ynab.account),
                          ),
                          for (final label in [Ynab.ynab, Ynab.pecule])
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
                      Ynab.toAssign,
                      check.ynabToAssign,
                      check.toAssign,
                      bold: true,
                    ),
                  ],
                ),
              ),
              for (final note in [
                if (check.ynabToAssign == null) Ynab.toAssignNotGiven,
                if (toAssignOff && plan.cardCategories.isNotEmpty)
                  Ynab.toAssignCards,
                if (toAssignOff && changed) Ynab.toAssignChoices,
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
            Ynab.todo,
            _Todo(
              items: const [
                (PcIcons.target, Ynab.todoGoals, Ynab.todoGoalsText),
                (PcIcons.repeat, Ynab.todoScheduled, Ynab.todoScheduledText),
              ],
              onUseToken: onUseToken,
            ),
          )
        else if (plan.skippedGoals.isNotEmpty ||
            plan.skippedScheduled.isNotEmpty)
          LabeledBlock(
            Ynab.todo,
            _Todo(
              items: [
                if (plan.skippedGoals.isNotEmpty)
                  (
                    PcIcons.target,
                    Ynab.skippedGoals(plan.skippedGoals.length),
                    Ynab.skippedGoalsText(plan.skippedGoals),
                  ),
                if (plan.skippedScheduled.isNotEmpty)
                  (
                    PcIcons.repeat,
                    Ynab.skippedScheduled(plan.skippedScheduled.length),
                    Ynab.skippedScheduledText(plan.skippedScheduled),
                  ),
              ],
            ),
          )
        else
          _Note(
            PcIcons.check,
            Ynab.allIn(plan.goals, plan.scheduled.length),
            iconColor: c.ok,
            outlined: true,
          ),
        if (failed) const WarnNote(Ynab.failed),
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
                      Ynab.useToken,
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
                child: const Text(
                  Ynab.doneTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                done.match ? Ynab.doneMatch : Ynab.doneText,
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
                    (Ynab.doneAccounts, thousands(done.accounts)),
                    (Ynab.doneCategories, thousands(done.categories)),
                    (
                      Ynab.doneOperations,
                      done.operations == 0
                          ? Ynab.openingsOnly
                          : thousands(done.operations),
                    ),
                    if (extras != null)
                      (Ynab.doneExtras, '${extras.$1} · ${extras.$2}'),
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
              PrimaryButton(label: Ynab.openBudget, onTap: onOpenBudget),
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
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        PcIcon(PcIcons.sync, size: 16),
                        Text(
                          Ynab.openBank,
                          style: TextStyle(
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
                      Ynab.openDevices,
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
