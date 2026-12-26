import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/bank_sync.dart';
import '../../app/providers.dart';
import '../../budget/budget_math.dart';
import '../../core/month.dart';
import '../../data/database.dart';
import '../../import/bank_api.dart';
import '../../import/bank_sync.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../flow.dart';
import '../icons.dart';
import '../labels.dart';
import '../settings/settings_widgets.dart';
import '../transactions/day_picker.dart';
import '../widgets.dart';
import 'bank_app.dart';
import 'bank_flow.dart';
import 'bank_frequency.dart';
import 'bank_link.dart';
import 'bank_widgets.dart';

/// The bank connections, the application they go through, and what each
/// sync did. A phone stacks it all in one column; wider layouts show the
/// list beside the connection or the application.
class BankScreen extends ConsumerStatefulWidget {
  const BankScreen({
    super.key,
    required this.wide,
    required this.onOpenReview,
    required this.onImport,
    this.onBack,
    this.onLeave,
    this.connect = false,
  });

  final bool wide;
  final VoidCallback onOpenReview;
  final VoidCallback onImport;

  /// Null where the screen is reached from the navigation itself.
  final VoidCallback? onBack;

  /// Where the system back leads without [onBack], once nothing the screen
  /// opened is left to close.
  final VoidCallback? onLeave;

  /// Opens straight on the connection of a new bank.
  final bool connect;

  @override
  ConsumerState<BankScreen> createState() => _BankScreenState();
}

class _BankScreenState extends ConsumerState<BankScreen> {
  var _app = false;
  String? _selected;

  /// Set while a bank is being connected, or [_renew] renewed.
  var _flow = false;
  BankConnectionRow? _renew;

  /// The consent the flow takes up.
  BankConsent? _resume;

  /// Until the screen knows what [BankScreen.connect] opens.
  late var _arriving = widget.connect;

  BankProblem? _withdrawError;

  final _syncing = <String>{};

  /// What the last sync asked from this screen did, by connection.
  final _results = <String, BankLogEntry?>{};
  final _unfolded = <String>{};

  void _addBank(BankAppSettings app, {BankConsent? resume}) {
    if (!app.complete) return setState(() => _app = true);
    setState(() {
      _renew = null;
      _resume = resume;
      _flow = true;
    });
  }

  Future<void> _withdraw(BankConsent consent) async {
    final confirmed = await askPanel(
      context,
      title: l10n.bankKeptWithdrawTitle(consent.bank.name),
      text: l10n.bankKeptWithdrawText(consent.bank.name),
      confirm: l10n.bankKeptWithdraw,
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _withdrawError = null);
    try {
      await ref.read(bankSyncProvider).withdraw(consent);
    } on BankApiException catch (e) {
      if (mounted) setState(() => _withdrawError = e.problem);
    }
  }

  void _startRenew(BankConnectionRow connection) {
    setState(() {
      _renew = connection;
      _resume = null;
      _flow = true;
    });
  }

  Future<void> _sync(BankConnectionRow connection) async {
    setState(() {
      _syncing.add(connection.id);
      _results.remove(connection.id);
    });
    final entry = await ref.read(bankSyncProvider).sync(connection);
    if (!mounted) return;
    setState(() {
      _syncing.remove(connection.id);
      _results[connection.id] = entry;
    });
  }

  Future<void> _disconnect(BankConnectionRow connection) async {
    final confirmed = await askPanel(
      context,
      title: l10n.bankDisconnectTitle(connection.bank),
      text: l10n.bankDisconnectText(connection.bank),
      confirm: l10n.bankDisconnectConfirm,
      danger: true,
    );
    if (!confirmed) return;
    await ref.read(bankSyncProvider).disconnect(connection);
    if (mounted) setState(() => _results.remove(connection.id));
  }

  void _pickSince(BankLinkRow link) {
    final today = ref.read(todayProvider);
    showDayPicker(
      context,
      selected: link.since == null ? today : parseDay(link.since!),
      today: today,
      onPick: (day) async =>
          (await ref.read(repositoryProvider.future))
              .setBankLinkSince(link, dayKey(day)),
    );
  }

  Future<void> _pickAccount(
    BankLinkRow link,
    BankConnectionRow connection,
  ) async {
    final linked = await pickAccountOfBank(context, ref, link);
    if (!linked || !mounted) return;
    final data = await (await ref.read(repositoryProvider.future)).load();
    final leads = data.bankLinks.any(
      (l) => l.id == link.id && l.accountId != null,
    );
    if (leads && mounted) await _sync(connection);
  }

  Widget _chip(
    BuildContext context, {
    required String icon,
    required String label,
    required String semanticLabel,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 6,
      semanticLabel: semanticLabel,
      // The label says the text already.
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              PcIcon(icon, size: 14, color: c.textSecondary),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) =>
          _build(context, split: widget.wide && box.maxWidth >= _splitFrom),
    );
  }

  /// The narrowest content beside which the list keeps its width and the
  /// connection room enough for its text: below it, one column as on a
  /// phone.
  static const _splitFrom = 720.0;

  Widget _build(BuildContext context, {required bool split}) {
    final c = context.colors;
    final m = context.metrics;
    final wide = split;
    final data = ref.watch(budgetDataProvider).value;
    final device = ref.watch(bankDeviceProvider).value;
    final app = ref.watch(bankAppProvider).value;
    final kept = ref.watch(bankConsentsProvider).value;
    if (data == null || device == null || app == null || kept == null) {
      return const SizedBox();
    }
    if (_arriving) {
      _arriving = false;
      // The flow could not list a single bank without an application, and
      // would ask again for a consent that is there to take up.
      if (!app.complete) {
        _app = true;
      } else if (kept.isEmpty) {
        _flow = true;
      }
    }
    final now = ref.read(clockProvider)();
    final connections = [
      for (final b in data.bankConnections)
        if (!b.deleted) b,
    ];
    final selected =
        connections.where((b) => b.id == _selected).firstOrNull ??
        connections.firstOrNull;

    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: l10n.commonUndo(undoable),
            onTap: () async =>
                (await ref.read(repositoryProvider.future)).undo(),
          );

    final appRow = _card(
      context,
      on: wide && _app,
      tile: IconTile(
        PcIcons.key,
        foreground: c.textSecondary,
        background: c.surfaceMuted,
      ),
      title: l10n.bankAppTitle,
      sub: BankLabels.appSub(app),
      trailing: PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
      onTap: () => setState(() => _app = true),
    );

    final log = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        CapsLabel(l10n.bankLog),
        LinedCard(
          large: true,
          children: [
            if (device.log.isEmpty)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  l10n.bankLogEmpty,
                  style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                ),
              ),
            for (final e in device.log.take(8))
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: e.failed
                            ? c.warn
                            : e.added > 0
                            ? c.ok
                            : c.line,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        connections.length > 1 || e.connection != selected?.id
                            ? '${e.bank} · ${BankLabels.entry(e)}'
                            : BankLabels.entry(e),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: e.failed
                              ? c.warn
                              : e.added > 0
                              ? c.text
                              : c.textTertiary,
                        ),
                      ),
                    ),
                    Text(
                      BankLabels.logAt(e.at, now),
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
      ],
    );

    final connectionCards = [
      for (final b in connections)
        _card(
          context,
          on: wide && !_app && b.id == selected?.id,
          tile: const IconTile(PcIcons.accounts),
          title: b.bank,
          sub: BankLabels.connectionSub(
            data.bankLinks
                .where((l) => !l.deleted && l.connectionId == b.id)
                .length,
            device.times[b.id]?.success,
            now,
          ),
          trailing: _statusTag(
            context,
            bankStatus(b, now: now, last: device.lastOf(b.id)),
            ready: app.complete,
          ),
          onTap: () => setState(() {
            _selected = b.id;
            _app = false;
          }),
        ),
    ];

    final detail = selected == null
        ? _empty(context, app)
        : _detail(context, data, device, selected, now, ready: app.complete);

    final keptCards = [
      for (final consent in kept) _keptCard(context, app, consent),
      if (_withdrawError case final problem? when kept.isNotEmpty)
        WarnNote(BankLabels.flowProblem(problem)),
    ];

    final Widget screen;
    if (wide) {
      final left = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (connections.isNotEmpty) ...[
            CapsLabel(l10n.bankConnections),
            const SizedBox(height: 8),
            for (final card in connectionCards) ...[
              card,
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
          ],
          if (keptCards.isNotEmpty) ...[
            CapsLabel(l10n.bankKept),
            const SizedBox(height: 8),
            for (final card in keptCards) ...[card, const SizedBox(height: 8)],
            const SizedBox(height: 8),
          ],
          CapsLabel(l10n.bankConfiguration),
          const SizedBox(height: 8),
          appRow,
          const SizedBox(height: 16),
          log,
        ],
      );
      screen = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.commonBankSync,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        l10n.bankSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                      ),
                    ],
                  ),
                ),
                ?undo,
                RowButton(
                  label: l10n.commonImportFile,
                  icon: PcIcons.upload,
                  onTap: widget.onImport,
                ),
                RowButton(
                  label: l10n.bankAddBank,
                  icon: PcIcons.plus,
                  tone: ButtonTone.accent,
                  onTap: () => _addBank(app),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: MediaQuery.sizeOf(context).width >= 1100 ? 360 : 340,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: c.line)),
                  ),
                  child: left,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: KeyedSubtree(
                            key: ValueKey(_app ? 'app' : selected?.id),
                            child: _app
                                ? const BankAppPane(wide: true)
                                : detail,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      final header = Container(
        height: m.barHeight,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.only(left: 4, right: 16),
        child: Row(
          spacing: 4,
          children: [
            if (_app || widget.onBack != null)
              IconAction(
                icon: const PcIcon(PcIcons.back, size: 24),
                label: l10n.commonBack,
                onTap: _app
                    ? () => setState(() => _app = false)
                    : widget.onBack,
              )
            else
              const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  _app ? l10n.bankAppTitle : l10n.commonBankSync,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            if (!_app) ?undo,
          ],
        ),
      );
      screen = SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_app),
                    child: _app
                        ? const BankAppPane(wide: false)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 16,
                            children: [
                              if (connections.length > 1)
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 8,
                                  children: [
                                    CapsLabel(l10n.bankConnections),
                                    ...connectionCards,
                                  ],
                                ),
                              detail,
                              if (keptCards.isNotEmpty)
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 8,
                                  children: [
                                    CapsLabel(l10n.bankKept),
                                    ...keptCards,
                                  ],
                                ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 4,
                                children: [
                                  _outlined(
                                    context,
                                    l10n.bankAddBank,
                                    () => _addBank(app),
                                  ),
                                  Center(
                                    child: TextAction(
                                      label: l10n.bankRatherImport,
                                      icon: PcIcons.upload,
                                      fontSize: 14,
                                      onTap: widget.onImport,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 8,
                                children: [
                                  CapsLabel(l10n.bankConfiguration),
                                  appRow,
                                ],
                              ),
                              log,
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // A single column shows the application in place of the list, which
    // back returns to. The flow over the screen takes back itself; what was
    // open is read as built, since the flow's own handler may close it
    // before this one runs.
    final flowOpen = _flow;
    final appOpen = !split && _app;
    final leave = widget.onBack ?? widget.onLeave;
    return PopScope(
      canPop: !flowOpen && !appOpen && leave == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || flowOpen) return;
        if (appOpen) {
          setState(() => _app = false);
        } else {
          leave?.call();
        }
      },
      child: Stack(
        children: [
          Positioned.fill(child: screen),
          if (_flow)
            Positioned.fill(
              child: BankFlow(
                key: ValueKey(_renew?.id ?? _resume?.sessionId),
                wide: widget.wide,
                renew: _renew,
                resume: _resume,
                onClose: () => setState(() => _flow = false),
                onOpenReview: widget.onOpenReview,
              ),
            ),
        ],
      ),
    );
  }

  /// Not [ready] without the key: the bank is connected, but from elsewhere.
  Widget _statusTag(
    BuildContext context,
    BankStatus status, {
    required bool ready,
  }) {
    final c = context.colors;
    if (!ready && status == BankStatus.connected) {
      return BankTag(l10n.bankKeyMissing, fg: c.warn, bg: c.warnBackground);
    }
    final (fg, bg) = switch (status) {
      BankStatus.connected => (c.ok, c.okBackground),
      BankStatus.renewSoon => (c.warn, c.warnBackground),
      BankStatus.failing => (c.warn, c.warnBackground),
      BankStatus.expired => (c.bad, c.badBackground),
    };
    return BankTag(BankLabels.status(status), fg: fg, bg: bg);
  }

  Widget _card(
    BuildContext context, {
    required bool on,
    required Widget tile,
    required String title,
    required String sub,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    final radius = BorderRadius.circular(context.metrics.radiusLarge);
    return Tappable(
      onTap: onTap,
      selected: on,
      radius: context.metrics.radiusLarge,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: on ? c.accentSoft : c.surface,
          borderRadius: radius,
          border: Border.all(color: on ? c.accent : c.line),
        ),
        child: Row(
          spacing: 12,
          children: [
            tile,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _outlined(BuildContext context, String label, VoidCallback onTap) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            PcIcon(PcIcons.plus, color: c.text),
            Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  /// A consent left by a budget deleted.
  Widget _keptCard(
    BuildContext context,
    BankAppSettings app,
    BankConsent consent,
  ) {
    final bank = consent.bank.name;
    return BankSection(
      padding: const EdgeInsets.all(14),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              bank,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Text(
              l10n.bankKeptText(dayMonthYear(consent.validUntil.toLocal())),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: context.colors.textTertiary,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            RowButton(
              label: l10n.bankKeptResume,
              semanticLabel: l10n.commonLabelValue(l10n.bankKeptResume, bank),
              tone: ButtonTone.accent,
              onTap: () => _addBank(app, resume: consent),
            ),
            RowButton(
              label: l10n.bankKeptWithdraw,
              semanticLabel: l10n.commonLabelValue(l10n.bankKeptWithdraw, bank),
              tone: ButtonTone.danger,
              onTap: () => _withdraw(consent),
            ),
          ],
        ),
      ],
    );
  }

  Widget _empty(BuildContext context, BankAppSettings app) {
    final c = context.colors;
    final ready = app.complete;
    return BankSection(
      spacing: 14,
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          spacing: 12,
          children: [
            IconTile(
              ready ? PcIcons.accounts : PcIcons.key,
              size: 44,
              iconSize: 22,
              foreground: ready ? null : c.textSecondary,
              background: ready ? null : c.surfaceMuted,
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  ready ? l10n.bankNoConnection : l10n.bankNotConfigured,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        Text(
          ready ? l10n.bankNoConnectionText : l10n.bankNotConfiguredText,
          style: TextStyle(fontSize: 13.5, height: 1.5, color: c.textSecondary),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: RowButton(
            label: ready ? l10n.bankAddBank : l10n.bankConfigure,
            icon: ready ? PcIcons.plus : PcIcons.key,
            tone: ButtonTone.accent,
            onTap: () => _addBank(app),
          ),
        ),
      ],
    );
  }

  Widget _detail(
    BuildContext context,
    BudgetData data,
    BankDeviceState device,
    BankConnectionRow connection,
    DateTime now, {
    required bool ready,
  }) {
    final c = context.colors;
    final busy = _syncing.contains(connection.id);
    final times = device.times[connection.id];
    final last = device.lastOf(connection.id);
    final status = bankStatus(connection, now: now, last: last);
    final expired = status == BankStatus.expired;
    final result = _results[connection.id];
    final left = expired ? 0 : consentDaysLeft(connection, now) ?? 0;
    final total = connection.consentDays ?? maxConsentDays;
    final until = last != null && last.closed
        ? last.at
        : DateTime.tryParse(connection.validUntil ?? '')?.toLocal();
    final open = _unfolded.contains(connection.id);
    final links = [
      for (final l in data.bankLinks)
        if (!l.deleted && l.connectionId == connection.id) l,
    ];
    final accounts = {
      for (final a in data.accounts)
        if (!a.deleted) a.id: a,
    };
    final balances = accountBalances(data);
    final frequency = frequencyOf(connection.frequency);
    final custom = !BankFrequency.presets.contains(frequency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        BankSection(
          spacing: 14,
          children: [
            Row(
              spacing: 12,
              children: [
                const IconTile(PcIcons.accounts, size: 44, iconSize: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          connection.bank,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _statusTag(context, status, ready: ready),
                          Text(
                            busy
                                ? l10n.bankQuerying
                                : BankLabels.synced(times?.success, now),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SyncButton(
              label: busy ? l10n.bankSyncing : l10n.commonSync,
              busy: busy,
              onTap: ready && !expired ? () => _sync(connection) : null,
            ),
            if (!ready) ...[
              BankNote(
                l10n.bankKeyMissingNote,
                icon: PcIcons.key,
                fg: c.warn,
                bg: c.warnBackground,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: RowButton(
                  label: l10n.bankKeyAdd,
                  icon: PcIcons.key,
                  tone: ButtonTone.accent,
                  onTap: () => setState(() => _app = true),
                ),
              ),
            ],
            if (result != null && !busy)
              result.failed
                  ? BankNote(
                      BankLabels.entry(result),
                      icon: PcIcons.warn,
                      fg: c.warn,
                      bg: c.warnBackground,
                    )
                  : Semantics(
                      liveRegion: true,
                      child: Material(
                        color: c.okBackground,
                        borderRadius: BorderRadius.circular(
                          context.metrics.radius,
                        ),
                        child: InkWell(
                          onTap: widget.onOpenReview,
                          borderRadius: BorderRadius.circular(
                            context.metrics.radius,
                          ),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              spacing: 10,
                              children: [
                                PcIcon(PcIcons.check, size: 16, color: c.ok),
                                Expanded(
                                  child: Text(
                                    l10n.bankAdded(result.added),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.ok,
                                    ),
                                  ),
                                ),
                                Text(
                                  l10n.commonToReview,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: c.ok,
                                  ),
                                ),
                                PcIcon(PcIcons.chevR, size: 16, color: c.ok),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
          ],
        ),
        BankSection(
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      CapsLabel(l10n.bankConsent),
                      if (until != null)
                        Text(
                          expired
                              ? l10n.bankEndedOn(longDate(until))
                              : l10n.bankValidUntil(longDate(until)),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                RowButton(
                  label: l10n.bankRenew,
                  tone: expired ? ButtonTone.accent : ButtonTone.plain,
                  onTap: ready ? () => _startRenew(connection) : null,
                ),
              ],
            ),
            Meter(
              percent: (100 * left / total).round().clamp(0, 100),
              color: status == BankStatus.connected ? c.accent : c.warn,
              height: 6,
            ),
            if (expired)
              Text(
                l10n.bankExpiredText,
                style: TextStyle(fontSize: 12.5, color: c.bad),
              )
            else
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$left',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: left <= bankRenewNotice ? c.warn : c.ok,
                      ).amount,
                    ),
                    TextSpan(
                      text: l10n.bankDaysLeft(left, total, bankRenewNotice),
                    ),
                  ],
                ),
                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
              ),
            Tappable(
              onTap: () => setState(() {
                if (!_unfolded.remove(connection.id)) {
                  _unfolded.add(connection.id);
                }
              }),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  spacing: 8,
                  children: [
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: PcIcon(
                        PcIcons.chevD,
                        size: 16,
                        color: c.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.bankWhatIfExpires,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Fold(
              open: open,
              child: BankNote(
                l10n.bankExpiryText,
                icon: PcIcons.warn,
                fg: c.warn,
                bg: c.warnBackground,
              ),
            ),
          ],
        ),
        BankSection(
          spacing: 4,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            CapsLabel(l10n.bankLinked),
            if (links.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  l10n.bankNoLinks,
                  style: TextStyle(fontSize: 13.5, color: c.textTertiary),
                ),
              ),
            for (final (i, link) in links.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: i == links.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: c.line)),
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            spacing: 8,
                            children: [
                              Flexible(
                                child: Text(
                                  accounts[link.accountId]?.name ?? link.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (link.iban != null)
                                Text(
                                  link.iban!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textTertiary,
                                  ).amount,
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (accounts.containsKey(link.accountId))
                                Amount(
                                  balances[link.accountId] ?? 0,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: (balances[link.accountId] ?? 0) < 0
                                        ? c.bad
                                        : c.textSecondary,
                                  ),
                                ),
                              if (accounts[link.accountId] case final a?) ...[
                                if (link.since case final since?)
                                  _chip(
                                    context,
                                    icon: PcIcons.calendar,
                                    label: l10n.bankSince(
                                      dayMonthYear(parseDay(since)),
                                    ),
                                    semanticLabel: l10n.bankSinceOf(
                                      a.name,
                                      dayMonthYear(parseDay(since)),
                                    ),
                                    onTap: () => _pickSince(link),
                                  ),
                              ] else
                                Text(
                                  l10n.bankUnlinked,
                                  style: TextStyle(fontSize: 13, color: c.warn),
                                ),
                              _chip(
                                context,
                                icon: PcIcons.accounts,
                                label: accounts.containsKey(link.accountId)
                                    ? l10n.bankChangeAccount
                                    : l10n.bankPickAccount,
                                semanticLabel: l10n.flowSelect(
                                  l10n.bankDestination(link.name),
                                  accounts[link.accountId]?.name ??
                                      l10n.bankUnlinked,
                                ),
                                onTap: () => _pickAccount(link, connection),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (accounts[link.accountId] case final a?)
                      PcSwitch(
                        value: link.enabled,
                        label: l10n.bankImportOf(a.name),
                        onChanged: (on) async =>
                            (await ref.read(repositoryProvider.future))
                                .setBankLinkEnabled(link, on),
                      ),
                  ],
                ),
              ),
          ],
        ),
        BankSection(
          spacing: 10,
          children: [
            BankHeading(l10n.commonFrequency, text: l10n.bankFrequencyText),
            Segments<BankFrequency?>(
              label: l10n.bankFrequencyGroup,
              options: [
                for (final f in BankFrequency.presets)
                  (f, BankLabels.frequencyShort(f)),
                (null, l10n.bankFrequencyCustom),
              ],
              selected: custom ? null : frequency,
              fill: true,
              onPick: (f) async => f == null
                  ? showBankFrequency(context, connection)
                  : (await ref.read(repositoryProvider.future))
                        .setBankFrequency(connection, f),
            ),
            if (custom)
              Align(
                alignment: Alignment.centerLeft,
                child: TextAction(
                  label: BankLabels.frequencyName(frequency),
                  icon: PcIcons.edit,
                  onTap: () => showBankFrequency(context, connection),
                ),
              ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextAction(
            label: l10n.bankDisconnect,
            icon: PcIcons.x,
            color: c.bad,
            fontSize: 14,
            onTap: () => _disconnect(connection),
          ),
        ),
      ],
    );
  }
}
