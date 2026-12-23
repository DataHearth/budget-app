import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_switcher.dart';
import '../../app/backup.dart';
import '../../app/bank_sync.dart';
import '../../app/budgets.dart';
import '../../app/device_sync.dart';
import '../../app/preferences.dart';
import '../../app/providers.dart';
import '../../app/sealed_backup.dart';
import '../../budget/budget_math.dart';
import '../../budget/payees.dart';
import '../../budget/schedule.dart';
import '../../budget/settings.dart';
import '../../budget/split.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/budget_repository.dart';
import '../../import/bank_sync.dart';
import '../../theme/pecule_theme.dart';
import '../budgets/budgets_panel.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../stats/stats_export.dart';
import '../sync/sync_line.dart';
import '../widgets.dart';
import 'backup_password.dart';
import 'categories_screen.dart';
import 'devices_section.dart';
import 'lock.dart';
import 'payees_section.dart';
import 'settings_widgets.dart';

enum SettingsSection {
  budget(Prefs.budget, PcIcons.budget),
  devices(Prefs.devices, PcIcons.devices),
  language(Prefs.language, PcIcons.note),
  categories(Prefs.categories, PcIcons.menu),
  payees(Prefs.payees, PcIcons.tag),
  display(Prefs.display, PcIcons.eye),
  security(Prefs.security, PcIcons.lock),
  data(Prefs.data, PcIcons.download),
  about(Prefs.about, PcIcons.info);

  const SettingsSection(this.title, this.icon);

  final String title;
  final String icon;
}

typedef PickedFile = ({String name, Uint8List bytes});

Future<PickedFile?> _pickBackup() async {
  final file = await openFile(
    acceptedTypeGroups: [
      // Phones pick by MIME type: filtering there would grey out a JSON
      // file saved without one.
      if (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows)
        const XTypeGroup(label: 'JSON', extensions: ['json']),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Overridden in tests, which cannot open the system's file dialog.
final backupPickerProvider = Provider<Future<PickedFile?> Function()>(
  (ref) => _pickBackup,
);

final _deviceCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(deviceSyncProvider.select((s) => s.devices.length)),
);

String _two(int n) => n.toString().padLeft(2, '0');

String _day(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Every transaction of the budget, one per line, newest first.
CsvTable transactionsTable(BudgetData data) {
  final accounts = {for (final a in data.accounts) a.id: a.name};
  final categories = {for (final c in data.categories) c.id: c.name};
  final rows = [
    for (final t in data.transactions)
      if (!t.deleted) t,
  ]..sort((a, b) => (b.date ?? '').compareTo(a.date ?? ''));
  return (
    title: Prefs.csvTitle,
    header: Prefs.csvHeader,
    rows: [
      for (final t in rows)
        [
          t.date ?? '',
          accounts[t.accountId] ?? '',
          t.payee,
          t.transferId != null
              ? Prefs.transfer
              : t.inflow
              ? Prefs.inflow
              : t.isSplit
              ? [
                  for (final share in t.splitShares)
                    '${categories[share.categoryId] ?? ''} '
                        '${csvCents(share.amount)}',
                ].join(' + ')
              : categories[t.categoryId] ?? '',
          t.memo,
          csvCents(t.amount),
          t.cleared ? Prefs.yes : Prefs.no,
          t.pending ? Prefs.yes : Prefs.no,
        ],
    ],
  );
}

/// The « Plus » tab of a phone and the settings of wider layouts: a home
/// that leads to the [section]s, each shown on its own page on a phone and
/// next to their list on wider layouts.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({
    super.key,
    required this.wide,
    required this.desktop,
    required this.section,
    required this.onSection,
    required this.onOpenReview,
    required this.onOpenScheduled,
    required this.onImport,
    this.onOpenBank,
    this.onOpenYnab,
    this.onBack,
  });

  final bool wide;

  /// A pointer-driven large screen: two columns of fields, checkboxes.
  final bool desktop;
  final SettingsSection? section;
  final ValueChanged<SettingsSection?> onSection;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenScheduled;
  final VoidCallback onImport;

  /// Null until bank sync exists: its entry then says so.
  final VoidCallback? onOpenBank;

  /// Null until the YNAB import exists: its entry then says so.
  final VoidCallback? onOpenYnab;

  /// Leads back to the screen a section was opened from, on a phone.
  final VoidCallback? onBack;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String? _toast;
  var _toastOk = true;
  Timer? _toastTimer;

  /// `run` while a backup is written, then `done`.
  String? _backing;

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  bool get _touch {
    final p = Theme.of(context).platform;
    return p != TargetPlatform.linux &&
        p != TargetPlatform.macOS &&
        p != TargetPlatform.windows;
  }

  void _show(String message, {bool ok = true}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = message;
      _toastOk = ok;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _act(Future<void> Function(BudgetRepository repo) f) async =>
      f(await ref.read(repositoryProvider.future));

  Future<void> _pref(String key, String? value) =>
      ref.read(preferencesProvider.notifier).set(key, value);

  Future<void> _setBiometrics(bool on) async {
    // Asked for at once: iOS asks the user to allow Face ID the first time.
    if (on && !await ref.read(biometricPromptProvider)()) {
      if (mounted) _show(Prefs.biometricsFailed, ok: false);
      return;
    }
    await _pref('biometrics', '$on');
  }

  Future<void> _stopEncrypting() async {
    final sure = await askPanel(
      context,
      title: Prefs.stopEncrypting,
      text: Prefs.stopEncryptingText,
      confirm: Prefs.stopEncryptingConfirm,
    );
    if (sure) await _pref('backup_key', null);
  }

  Future<void> _backupNow() async {
    if (_backing == 'run') return;
    setState(() => _backing = 'run');
    try {
      final file = await ref.read(backupsProvider).now();
      if (!mounted) return;
      if (file == null) {
        setState(() => _backing = null);
        _show(Prefs.backupFailed, ok: false);
      } else {
        setState(() => _backing = 'done');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _backing = null);
      _show(Prefs.backupFailed, ok: false);
    }
  }

  Future<void> _restore() async {
    final dir = await ref.read(backupsProvider).directory();
    final files = dir == null ? const <File>[] : await listBackups(dir);
    final others = await ref.read(backupsProvider).others();
    if (!mounted) return;
    PickedFile? picked;
    String? fromDevice;
    await showPanel(context, (context) {
      final c = context.colors;
      Widget item(String title, String? subtitle, VoidCallback onTap) =>
          Tappable(
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(
                minHeight: context.metrics.controlHeight + 12,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 1,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                ],
              ),
            ),
          );
      Widget copy(File f) => item(f.uri.pathSegments.last, null, () {
        fromDevice = f.path;
        Navigator.of(context).pop();
      });
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PanelHeader(title: Prefs.restorePick),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  if (files.isEmpty)
                    Text(
                      Prefs.restoreNone,
                      style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                    ),
                  ...files.map(copy),
                  for (final (:budget, :files) in others) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Semantics(
                        header: true,
                        child: Text(
                          Prefs.restoreFrom(budget),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    ...files.map(copy),
                  ],
                  item(Prefs.restoreOther, Prefs.restoreOtherDesc, () async {
                    picked = await ref.read(backupPickerProvider)();
                    if (context.mounted) Navigator.of(context).pop();
                  }),
                ],
              ),
            ),
          ),
        ],
      );
    });
    final path = fromDevice;
    if (path != null) {
      picked = (
        name: File(path).uri.pathSegments.last,
        bytes: await File(path).readAsBytes(),
      );
    }
    final file = picked;
    if (file == null || !mounted) return;
    final Map<String, Object?>? backup;
    try {
      backup = await openBackup(context, file.bytes);
    } on BackupException catch (e) {
      _show(Prefs.backupProblem(e.problem), ok: false);
      return;
    }
    if (backup == null || !mounted) return;
    final sure = await askPanel(
      context,
      title: Prefs.restoreTitle(file.name),
      text: Prefs.restoreText,
      confirm: Prefs.restoreConfirm,
    );
    if (!sure) return;
    try {
      await _act((r) => r.restore(backup!));
      if (mounted) _show(Prefs.restored);
    } on FormatException {
      if (mounted) _show(Prefs.restoreBad, ok: false);
    }
  }

  Future<void> _save(String name, String content) async {
    try {
      final saved = await ref.read(fileSaverProvider)(name, content);
      if (saved != null && mounted) _show(Prefs.exported(saved));
    } catch (_) {
      if (mounted) _show(Prefs.exportFailed, ok: false);
    }
  }

  Future<void> _exportCsv(BudgetData data) => _save(
    'pecule-operations-${_day(ref.read(todayProvider))}.csv',
    csvDocument([transactionsTable(data)]),
  );

  Future<void> _exportJson() async {
    final key = ref.read(prefsProvider).backupKey;
    final repo = await ref.read(repositoryProvider.future);
    await _save(
      'pecule-sauvegarde-${_day(ref.read(todayProvider))}.json',
      await backupText(await repo.snapshot(), key),
    );
  }

  Future<void> _deleteBudget(String name) async {
    final sure = await showPanel<bool>(
      context,
      (_) =>
          _DeleteBudget(name: name, paired: ref.read(_deviceCountProvider) > 0),
    );
    if (sure != true || !mounted) return;
    await ref.read(budgetsProvider).delete();
  }

  Future<void> _open(String url) async {
    if (await ref.read(linkOpenerProvider)(Uri.parse(url))) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) _show(Prefs.linkCopied, ok: false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final section =
        widget.section ?? (widget.wide ? SettingsSection.budget : null);
    final undoable = ref.watch(undoableProvider).value;
    final undo = undoable == null
        ? null
        : IconAction(
            icon: const PcIcon(PcIcons.undo),
            label: Prefs.undo(undoable),
            onTap: () => _act((r) => r.undo()),
          );

    final Widget body;
    if (widget.wide) {
      body = Column(
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      Prefs.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                ?undo,
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionNav(
                  current: section!,
                  budgetName: _budgetName(data),
                  onPick: widget.onSection,
                ),
                Expanded(child: _panel(context, data, section)),
              ],
            ),
          ),
        ],
      );
    } else if (section == null) {
      body = _home(context, data);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: context.metrics.barHeight,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 8, top: 4),
              child: Row(
                spacing: 4,
                children: [
                  IconAction(
                    icon: const PcIcon(PcIcons.back, size: 24),
                    label: widget.onBack == null
                        ? Prefs.backHome
                        : Prefs.backFrom,
                    onTap: widget.onBack ?? () => widget.onSection(null),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                  ?undo,
                ],
              ),
            ),
          ),
          Expanded(child: _panel(context, data, section)),
        ],
      );
    }

    // Back on the Plus home is the shell's: it leads to the budget.
    final home = widget.wide || section == null;
    return PopScope(
      canPop: home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !home) {
          (widget.onBack ?? () => widget.onSection(null))();
        }
      },
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(child: body),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _toast == null
                        ? const SizedBox.shrink()
                        : ToastPill(
                            _toast!,
                            key: ValueKey(_toast),
                            ok: _toastOk,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _budgetName(BudgetData data) =>
      readSettings(data.settings).name ?? Prefs.untitled;

  String _summary(BudgetData data, SettingsSection section) {
    switch (section) {
      case SettingsSection.budget:
        return Prefs.budgetSummary;
      case SettingsSection.devices:
        return SyncLabels.summary(ref.watch(_deviceCountProvider));
      case SettingsSection.language:
        return Prefs.languageSummary;
      case SettingsSection.categories:
        return Prefs.categoriesSummary(
          data.groups.where((g) => !g.deleted).length,
          data.categories.where((c) => !c.deleted && !c.hidden).length,
        );
      case SettingsSection.payees:
        final all = payeeList(data);
        return Prefs.payeesSummary(
          all.length,
          all.fold(0, (n, p) => n + p.rules.length),
        );
      case SettingsSection.display:
        return Prefs.displaySummary;
      case SettingsSection.security:
        return Prefs.securitySummary;
      case SettingsSection.data:
        return Prefs.dataSummary;
      case SettingsSection.about:
        return Prefs.aboutSummary;
    }
  }

  Widget _home(BuildContext context, BudgetData data) {
    final c = context.colors;
    final m = context.metrics;
    final review = ref.watch(reviewCountProvider);
    final next = upcoming(data).firstOrNull;
    final name = _budgetName(data);
    final bankNow = ref.read(clockProvider)();
    final bankDevice = ref.watch(bankDeviceProvider).value;
    final banks = [
      for (final b in data.bankConnections)
        if (!b.deleted) b,
    ];
    final bankLast = [for (final b in banks) bankDevice?.times[b.id]?.success]
        .nonNulls
        .fold<DateTime?>(
          null,
          (last, t) => last == null || t.isAfter(last) ? t : last,
        );

    Widget card(List<Widget> rows) => Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(m.radiusLarge),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: c.line)),
              ),
              child: row,
            ),
        ],
      ),
    );

    Widget row({
      required String icon,
      required String label,
      required String description,
      required VoidCallback? onTap,
      int badge = 0,
    }) {
      final enabled = onTap != null;
      return Tappable(
        onTap: onTap,
        semanticLabel: badge > 0 ? reviewEntry(label, badge) : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
          child: Row(
            spacing: 14,
            children: [
              PcIcon(icon, color: enabled ? c.textSecondary : c.textTertiary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: enabled ? c.text : c.textTertiary,
                      ),
                    ),
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                    ),
                  ],
                ),
              ),
              if (badge > 0) CountBadge(badge, soft: true),
              if (enabled)
                PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        SizedBox(
          height: m.barHeight,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: const Text(
                Prefs.more,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(m.radiusLarge),
                side: BorderSide(color: c.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Tappable(
                radius: m.radiusLarge,
                onTap: () => showBudgets(context),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: PcIcon(
                          PcIcons.budget,
                          size: 24,
                          color: c.onAccent,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            EveryMinute(
                              builder: (context, now) => Consumer(
                                builder: (context, ref, _) => Text(
                                  ref.watch(
                                    deviceSyncProvider.select(
                                      (s) => syncLine(s, now: now),
                                    ),
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textTertiary,
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              BudgetsLabels.card,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: c.accentText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PcIcon(PcIcons.chevR, color: c.textTertiary),
                    ],
                  ),
                ),
              ),
            ),
            card([
              row(
                icon: PcIcons.inbox,
                label: Prefs.review,
                description: Prefs.reviewDesc(review),
                badge: review,
                onTap: widget.onOpenReview,
              ),
              row(
                icon: PcIcons.repeat,
                label: Prefs.scheduled,
                description: Prefs.scheduledDesc(
                  next?.payee,
                  next == null ? null : parseDay(next.date!),
                ),
                onTap: widget.onOpenScheduled,
              ),
              row(
                icon: PcIcons.sync,
                label: Prefs.bank,
                description: BankLabels.settingsDesc(
                  banks.firstOrNull,
                  bankLast,
                  bankNow,
                  renew: banks.any(
                    (b) => bankStatus(b, now: bankNow) != BankStatus.connected,
                  ),
                ),
                onTap: widget.onOpenBank,
              ),
              row(
                icon: PcIcons.upload,
                label: Prefs.importFile,
                description: Prefs.importFileDesc,
                onTap: widget.onImport,
              ),
            ]),
            card([
              for (final s in SettingsSection.values)
                row(
                  icon: s.icon,
                  label: s.title,
                  description: _summary(data, s),
                  onTap: () => widget.onSection(s),
                ),
            ]),
            Center(
              child: Text(
                Prefs.footer,
                style: TextStyle(fontSize: 12, color: c.textTertiary),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _panel(BuildContext context, BudgetData data, SettingsSection s) {
    final c = context.colors;
    final padding = widget.wide
        ? const EdgeInsets.fromLTRB(28, 24, 28, 32)
        : const EdgeInsets.fromLTRB(16, 6, 16, 24);
    final header = widget.wide
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  s.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              Text(
                _summary(data, s),
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ],
          )
        : null;
    Widget limited(Widget child) => Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: child,
      ),
    );

    switch (s) {
      case SettingsSection.categories:
        return limited(
          CategoriesSection(
            key: const ValueKey('categories'),
            wide: widget.wide,
            touch: _touch,
            padding: padding,
            header: header,
          ),
        );
      case SettingsSection.payees:
        return PayeesSection(
          key: const ValueKey('payees'),
          wide: widget.wide,
          desktop: widget.desktop,
          padding: padding,
          header: header,
        );
      default:
        return ListView(
          key: ValueKey(s),
          padding: padding,
          children: [
            limited(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [?header, ..._blocks(context, data, s)],
              ),
            ),
          ],
        );
    }
  }

  List<Widget> _blocks(
    BuildContext context,
    BudgetData data,
    SettingsSection s,
  ) {
    final c = context.colors;
    final prefs = ref.watch(prefsProvider);
    final encrypted = prefs.backupKey != null;
    final settings = readSettings(data.settings);
    final columns = widget.desktop ? 2 : 1;

    final currency = PickField<Currency>(
      label: Prefs.currency,
      options: [
        for (final x in Currency.values) PickOption(x, currencyLabel(x)),
      ],
      selected: settings.format.currency,
      onPick: (x) => _act(
        (r) => r.setSetting(
          SettingKey.currency,
          x.name,
          label: Prefs.currencyLabel,
        ),
      ),
    );
    final numbers = PickField<NumberStyle>(
      label: Prefs.numbers,
      options: [
        for (final x in NumberStyle.values) PickOption(x, numberStyleLabel(x)),
      ],
      selected: settings.format.style,
      onPick: (x) => _act(
        (r) =>
            r.setSetting(SettingKey.numbers, x.name, label: Prefs.numbersLabel),
      ),
    );

    final weekStart = PickField<WeekStart>(
      label: Prefs.weekStart,
      options: [
        for (final x in WeekStart.values) PickOption(x, weekStartLabel(x)),
      ],
      selected: settings.weekStart,
      onPick: (x) => _act(
        (r) =>
            r.setSetting(SettingKey.weekStart, x.name, label: Prefs.weekStart),
      ),
    );
    final monthStart = settings.monthStart;
    Future<void> setMonthStart(MonthStart start) => _act(
      (r) => r.setSetting(
        SettingKey.monthStart,
        monthStartValue(start),
        label: Prefs.monthStart,
      ),
    );

    switch (s) {
      case SettingsSection.budget:
        return [
          SettingsBlock(
            title: Prefs.budget,
            form: true,
            columns: columns,
            children: [
              SavedField(
                label: Prefs.name,
                value: settings.name ?? '',
                hint: Prefs.nameHint,
                allowEmpty: true,
                onSave: (text) => _act(
                  (r) => r.setSetting(
                    SettingKey.name,
                    text.isEmpty ? null : text,
                    label: Prefs.nameLabel,
                  ),
                ),
              ),
              currency,
              numbers,
              PickField<MonthStartKind>(
                label: Prefs.monthStart,
                options: [
                  for (final x in MonthStartKind.values)
                    PickOption(x, monthStartLabel(x)),
                ],
                selected: monthStart.kind,
                onPick: (x) => setMonthStart(
                  x == MonthStartKind.first
                      ? firstOfMonth
                      : (
                          kind: x,
                          day: monthStart.day > 1 ? monthStart.day : 25,
                        ),
                ),
              ),
              if (monthStart.kind != MonthStartKind.first)
                PickField<int>(
                  label: monthStartDayLabel(monthStart.kind),
                  options: [
                    for (var d = 2; d <= lastMonthStart; d++)
                      PickOption(d, dayOption(d)),
                  ],
                  selected: monthStart.day,
                  onPick: (d) => setMonthStart((kind: monthStart.kind, day: d)),
                ),
            ],
          ),
          SettingsBlock(
            title: Prefs.upkeep,
            children: [
              SettingRow(
                label: Prefs.exportBudget,
                description: Prefs.exportBudgetDesc,
                trailing: RowButton(
                  label: Prefs.exportCta,
                  onTap: () => widget.onSection(SettingsSection.data),
                ),
              ),
            ],
          ),
        ];
      case SettingsSection.devices:
        final today = ref.watch(todayProvider);
        final last = ref.watch(lastBackupProvider).value;
        return [
          DevicesSection(onDone: _show),
          SettingsBlock(
            title: Prefs.backups,
            children: [
              SettingRow(
                label: Prefs.lastBackup,
                trailing: Text(
                  last == null ? Prefs.never : Prefs.backupWhen(last, today),
                  style: TextStyle(fontSize: 13.5, color: c.textSecondary),
                ),
              ),
              SettingRow(
                label: Prefs.backupNow,
                description: Prefs.backupNowDesc,
                trailing: RowButton(
                  label: switch (_backing) {
                    'run' => Prefs.backupRunning,
                    'done' => Prefs.backupDone,
                    _ => Prefs.backupCta,
                  },
                  onTap: _backing == 'run' ? null : _backupNow,
                ),
              ),
              ToggleRow(
                label: Prefs.autoBackup,
                description: Prefs.autoBackupDesc,
                value: prefs.autoBackup,
                onChanged: (on) => _pref('auto_backup', '$on'),
              ),
              if (prefs.autoBackup)
                SettingRow(
                  label: Prefs.backupEvery,
                  trailing: Segments<BackupEvery>(
                    label: Prefs.backupEvery,
                    options: [
                      for (final e in BackupEvery.values)
                        (e, Prefs.backupEveryLabel(e)),
                    ],
                    selected: prefs.backupEvery,
                    onPick: (e) => _pref('backup_every', e.name),
                  ),
                ),
              SettingRow(
                label: Prefs.restore,
                description: ref.watch(_deviceCountProvider) == 0
                    ? Prefs.restoreDesc
                    : '${Prefs.restoreDesc} ${Prefs.restoreDevices}',
                trailing: RowButton(label: Prefs.restoreCta, onTap: _restore),
              ),
            ],
          ),
        ];
      case SettingsSection.language:
        return [
          SettingsBlock(
            title: Prefs.appLanguage,
            children: [
              Semantics(
                checked: true,
                inMutuallyExclusiveGroup: true,
                label: Prefs.french,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  constraints: BoxConstraints(
                    minHeight: context.metrics.controlHeight + 20,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.accent, width: 6),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            const Text(
                              Prefs.french,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              Prefs.frenchDesc,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: Meter(percent: 100, color: c.accent),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text.rich(
                          amountSpan(percent0(100)),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                          ).amount,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Text(
                  Prefs.frenchOnly,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: c.textTertiary,
                  ),
                ),
              ),
            ],
          ),
          SettingsBlock(
            title: Prefs.regional,
            note: Prefs.regionalNote,
            form: true,
            columns: columns,
            children: [numbers, currency, weekStart],
          ),
        ];
      case SettingsSection.display:
        return [
          SettingsBlock(
            title: Prefs.appearance,
            children: [
              SettingRow(
                label: Prefs.theme,
                description: Prefs.themeDesc,
                trailing: Segments<ThemeChoice>(
                  label: Prefs.theme,
                  options: [
                    for (final t in ThemeChoice.values)
                      (t, Prefs.themeLabel(t)),
                  ],
                  selected: prefs.theme,
                  onPick: (t) => _pref('theme', t.name),
                ),
              ),
              SettingRow(
                label: Prefs.accent,
                description: Prefs.accentDesc,
                trailing: _Swatches(
                  selected: prefs.accent,
                  onPick: (a) => _pref('accent', a.name),
                ),
              ),
              SettingRow(
                label: Prefs.textSize,
                trailing: Segments<int>(
                  label: Prefs.textSize,
                  options: [
                    for (final (i, t) in Prefs.textSizes.indexed) (i, t),
                  ],
                  selected: prefs.textSize,
                  onPick: (i) => _pref('text', '$i'),
                ),
              ),
              if (widget.desktop)
                SettingRow(
                  label: Prefs.density,
                  description: Prefs.densityDesc,
                  trailing: Segments<bool>(
                    label: Prefs.density,
                    options: [
                      (false, Prefs.densities[0]),
                      (true, Prefs.densities[1]),
                    ],
                    selected: prefs.compact,
                    onPick: (on) => _pref('compact', '$on'),
                  ),
                ),
            ],
          ),
          SettingsBlock(
            title: Prefs.amounts,
            children: [
              ToggleRow(
                label: Prefs.hideDefault,
                description: Prefs.hideDefaultDesc,
                value: prefs.hideAmounts,
                onChanged: (on) => _pref('hide_amounts', '$on'),
              ),
              ToggleRow(
                label: Prefs.bars,
                description: Prefs.barsDesc,
                value: prefs.bars,
                onChanged: (on) => _pref('bars', '$on'),
              ),
            ],
          ),
          SettingsBlock(
            title: Prefs.startup,
            children: [
              SettingRow(
                label: Prefs.startScreen,
                trailing: Segments<StartScreen>(
                  label: Prefs.startScreen,
                  options: [
                    for (final x in StartScreen.values)
                      (x, Prefs.startLabel(x)),
                  ],
                  selected: prefs.start,
                  onPick: (x) => _pref('start', x.name),
                ),
              ),
            ],
          ),
        ];
      case SettingsSection.security:
        final locked = prefs.lockHash != null;
        final biometrics =
            _touch && (ref.watch(biometricsEnrolledProvider).value ?? false);
        return [
          SettingsBlock(
            title: Prefs.locking,
            children: [
              ToggleRow(
                label: Prefs.lock,
                description: Prefs.lockDesc,
                value: locked,
                onChanged: (on) =>
                    on ? setLockCode(context) : removeLockCode(context),
              ),
              if (locked && biometrics)
                ToggleRow(
                  label: Prefs.biometrics,
                  description: Prefs.biometricsDesc,
                  value: prefs.biometrics,
                  onChanged: _setBiometrics,
                ),
              if (locked)
                SettingRow(
                  label: Prefs.lockAfter,
                  description: Prefs.lockAfterDesc,
                  trailing: Segments<LockAfter>(
                    label: Prefs.lockAfter,
                    options: [
                      for (final a in LockAfter.values)
                        (a, Prefs.lockAfterLabel(a)),
                    ],
                    selected: prefs.lockAfter,
                    onPick: (a) => _pref('lock_after', a.name),
                  ),
                ),
              if (_touch)
                ToggleRow(
                  label: Prefs.hideInSwitcher,
                  description: Prefs.hideInSwitcherDesc(
                    blocksScreenshots:
                        ref.watch(switcherBlocksScreenshotsProvider).value ??
                        false,
                  ),
                  value: prefs.hideInSwitcher,
                  onChanged: (on) => _pref('hide_in_switcher', '$on'),
                ),
            ],
          ),
          SettingsBlock(
            title: Prefs.encryption,
            note: Prefs.encryptionNote,
            children: [
              SettingRow(
                label: SyncLabels.encrypted,
                description: SyncLabels.encryptedDesc,
                trailing: ToneTag(
                  SyncLabels.encryptedTag,
                  fg: c.ok,
                  bg: c.okBackground,
                ),
              ),
              ToggleRow(
                label: Prefs.encryptBackups,
                description: Prefs.encryptBackupsDesc,
                value: encrypted,
                onChanged: (on) =>
                    on ? setBackupPassword(context) : _stopEncrypting(),
              ),
              if (encrypted)
                SettingRow(
                  label: Prefs.backupPassword,
                  description: Prefs.backupPasswordDesc,
                  trailing: RowButton(
                    label: Prefs.backupPasswordCta,
                    onTap: () => setBackupPassword(context),
                  ),
                ),
            ],
          ),
        ];
      case SettingsSection.data:
        return [
          SettingsBlock(
            title: Prefs.importTitle,
            children: [
              SettingRow(
                label: Prefs.ynab,
                description: widget.onOpenYnab == null
                    ? '${Prefs.ynabDesc} ${Prefs.notYet}.'
                    : Prefs.ynabDesc,
                trailing: RowButton(
                  label: Prefs.ynabCta,
                  onTap: widget.onOpenYnab,
                ),
              ),
              SettingRow(
                label: Prefs.bankFile,
                description: Prefs.bankFileDesc,
                trailing: RowButton(
                  label: Prefs.importCta,
                  tone: ButtonTone.accent,
                  onTap: widget.onImport,
                ),
              ),
            ],
          ),
          SettingsBlock(
            title: Prefs.exportTitle,
            children: [
              SettingRow(
                label: Prefs.exportCsv,
                description: Prefs.exportCsvDesc,
                trailing: RowButton(
                  label: Prefs.exportCta,
                  semanticLabel: '${Prefs.exportCta} : ${Prefs.exportCsv}',
                  onTap: () => _exportCsv(data),
                ),
              ),
              SettingRow(
                label: Prefs.exportJson,
                description: encrypted
                    ? Prefs.exportJsonSealed
                    : Prefs.exportJsonDesc,
                trailing: RowButton(
                  label: Prefs.exportCta,
                  semanticLabel: '${Prefs.exportCta} : ${Prefs.exportJson}',
                  onTap: _exportJson,
                ),
              ),
            ],
          ),
          SettingsBlock(
            title: Prefs.danger,
            children: [
              SettingRow(
                label: Prefs.deleteBudget,
                description: Prefs.deleteBudgetDesc,
                color: c.bad,
                trailing: RowButton(
                  label: Prefs.deleteBudgetCta,
                  tone: ButtonTone.danger,
                  onTap: () => _deleteBudget(_budgetName(data)),
                ),
              ),
            ],
          ),
        ];
      case SettingsSection.about:
        return [
          SettingsBlock(
            title: Prefs.appName,
            children: [
              SettingRow(
                label: Prefs.version,
                trailing: Text(
                  appVersion,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: c.textSecondary,
                  ).amount,
                ),
              ),
              SettingRow(
                label: Prefs.source,
                description: '${Prefs.sourceDesc}\n$sourceUrl',
                trailing: RowButton(
                  label: Prefs.openLink,
                  semanticLabel: '${Prefs.openLink} : ${Prefs.source}',
                  onTap: () => _open(sourceUrl),
                ),
              ),
              SettingRow(
                label: Prefs.releases,
                description: '${Prefs.releasesDesc}\n$releasesUrl',
                trailing: RowButton(
                  label: Prefs.openLink,
                  semanticLabel: '${Prefs.openLink} : ${Prefs.releases}',
                  onTap: () => _open(releasesUrl),
                ),
              ),
            ],
          ),
        ];
      case SettingsSection.categories || SettingsSection.payees:
        return const [];
    }
  }
}

/// The permanent list of the sections, on wider layouts.
class _SectionNav extends StatelessWidget {
  const _SectionNav({
    required this.current,
    required this.budgetName,
    required this.onPick,
  });

  final SettingsSection current;
  final String budgetName;
  final ValueChanged<SettingsSection> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: Semantics(
        label: Prefs.sections,
        container: true,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tappable(
                onTap: () => showBudgets(context),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(m.radius),
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.accent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: PcIcon(PcIcons.budget, color: c.onAccent),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              budgetName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              BudgetsLabels.change,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            for (final s in SettingsSection.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Tappable(
                  onTap: () => onPick(s),
                  selected: s == current,
                  child: Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: s == current ? c.accentSoft : null,
                      borderRadius: BorderRadius.circular(m.radius),
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        PcIcon(
                          s.icon,
                          color: s == current ? c.accentText : c.text,
                        ),
                        Expanded(
                          child: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: s == current
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: s == current ? c.accentText : c.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The accent colours, each in the brightness shown.
class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onPick});

  final PeculeAccent selected;
  final ValueChanged<PeculeAccent> onPick;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Semantics(
      label: Prefs.accent,
      container: true,
      // Each swatch keeps a margin for the ring drawn around the chosen
      // one: the margins alone space them.
      child: Wrap(
        children: [
          for (final a in PeculeAccent.values)
            Builder(
              builder: (context) {
                final colors = PeculeColors.of(brightness, accent: a);
                final on = a == selected;
                return Tooltip(
                  message: a.label,
                  excludeFromSemantics: true,
                  child: Semantics(
                    button: true,
                    selected: on,
                    label: a.label,
                    child: GestureDetector(
                      onTap: () => onPick(a),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 30,
                        height: 30,
                        margin: const EdgeInsets.all(4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: on
                              ? [
                                  BoxShadow(
                                    color: context.colors.surface,
                                    spreadRadius: 2,
                                  ),
                                  BoxShadow(
                                    color: colors.accent,
                                    spreadRadius: 4,
                                  ),
                                ]
                              : null,
                        ),
                        child: on
                            ? PcIcon(
                                PcIcons.check,
                                size: 16,
                                color: colors.onAccent,
                              )
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Asks for the name of the budget before erasing it. Pops true to go on.
class _DeleteBudget extends StatefulWidget {
  const _DeleteBudget({required this.name, required this.paired});

  final String name;

  /// With other devices, which this one does not erase.
  final bool paired;

  @override
  State<_DeleteBudget> createState() => _DeleteBudgetState();
}

class _DeleteBudgetState extends State<_DeleteBudget> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ready = _typed.text.trim() == widget.name;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(title: Prefs.deleteBudgetTitle(widget.name)),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  widget.paired
                      ? '${Prefs.deleteBudgetText} ${Prefs.deleteBudgetDevices}'
                      : Prefs.deleteBudgetText,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: c.textSecondary,
                  ),
                ),
                LabeledField(
                  label: Prefs.deleteBudgetField,
                  controller: _typed,
                  hint: widget.name,
                  onChanged: (_) => setState(() {}),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    RowButton(
                      label: Prefs.cancel,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    RowButton(
                      label: Prefs.deleteBudgetConfirm,
                      tone: ButtonTone.dangerFill,
                      onTap: ready
                          ? () => Navigator.of(context).pop(true)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
