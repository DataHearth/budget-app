import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/account_types.dart';
import '../../budget/stored_names.dart';
import '../../core/money.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../panel.dart';
import '../widgets.dart';
import 'loan_fields.dart';

/// Asks for a new account. With [onConnectBank], connecting a bank is
/// offered first, as the other way to bring accounts in.
Future<void> showAddAccount(
  BuildContext context, {
  VoidCallback? onConnectBank,
}) {
  return showPanel(
    context,
    (_) => _AddAccountPanel(onConnectBank: onConnectBank),
  );
}

class _AddAccountPanel extends ConsumerStatefulWidget {
  const _AddAccountPanel({this.onConnectBank});

  final VoidCallback? onConnectBank;

  @override
  ConsumerState<_AddAccountPanel> createState() => _AddAccountPanelState();
}

class _AddAccountPanelState extends ConsumerState<_AddAccountPanel> {
  final _name = TextEditingController();
  final _balance = TextEditingController();
  final _loan = LoanControllers();
  var _type = accountTypes.first;
  var _nameMissing = false;
  var _balanceInvalid = false;
  var _loanChecked = false;
  late var _choosing = widget.onConnectBank != null;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _loan.dispose();
    super.dispose();
  }

  /// Cents typed in the balance field, 0 when it is empty, null when it is
  /// not an amount. A leading minus is accepted: an overdrawn account.
  int? get _typed {
    final text = _balance.text.trim().replaceAll('−', '-');
    if (text.isEmpty) return 0;
    final negative = text.startsWith('-');
    final cents = parseCents(negative ? text.substring(1) : text);
    if (cents == null) return null;
    return negative ? -cents : cents;
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    final typed = _typed;
    setState(() {
      _nameMissing = name.isEmpty;
      _balanceInvalid = typed == null;
      _loanChecked = true;
    });
    if (name.isEmpty || typed == null) return;
    final (type, kind) = _type;
    if (type == loanType && !_loan.valid) return;
    // What is owed is typed as a plain number; it is a debt all the same.
    final owed = kind == 'credit' || type == loanType;
    final repo = await ref.read(repositoryProvider.future);
    await repo.createAccount(
      name,
      kind: kind,
      type: type,
      balance: owed ? -typed.abs() : typed,
      today: ref.read(todayProvider),
      loan: type == loanType ? _loan.terms : null,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _choice(
    BuildContext context, {
    required String icon,
    required String title,
    required String text,
    required VoidCallback onTap,
  }) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
        ),
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(context.metrics.radius),
              ),
              child: PcIcon(icon, color: c.accentText),
            ),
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
            PcIcon(PcIcons.chevR, size: 16, color: c.textTertiary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    if (_choosing) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeader(title: l10n.commonAddAccount),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                _choice(
                  context,
                  icon: PcIcons.link,
                  title: l10n.commonConnectBank,
                  text: l10n.bankConnectChoiceText,
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onConnectBank!();
                  },
                ),
                _choice(
                  context,
                  icon: PcIcons.edit,
                  title: l10n.commonManualAccount,
                  text: l10n.bankManualChoiceText,
                  onTap: () => setState(() => _choosing = false),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final hint = switch (_type.$2) {
      'cash' => l10n.accountsCashHint,
      'credit' => l10n.accountsCreditHint,
      _ => l10n.accountsTrackingHint,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onConnectBank == null)
          PanelHeader(title: l10n.commonAddAccount)
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Row(
              spacing: 4,
              children: [
                IconAction(
                  icon: const PcIcon(PcIcons.back),
                  label: l10n.commonBack,
                  onTap: () => setState(() => _choosing = true),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.commonManualAccount,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                LabeledField(
                  label: l10n.commonName,
                  controller: _name,
                  hint: l10n.accountsNameHint,
                  autofocus: true,
                  error: _nameMissing ? l10n.accountsNameMissing : null,
                  onChanged: (_) {
                    if (_nameMissing) setState(() => _nameMissing = false);
                  },
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text(
                      l10n.commonType,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in accountTypes)
                          ChoicePill(
                            label: accountTypeLabel(type.$1),
                            selected: type == _type,
                            onTap: () => setState(() => _type = type),
                          ),
                      ],
                    ),
                  ],
                ),
                LabeledField(
                  label: l10n.accountsBalanceToday,
                  controller: _balance,
                  hint: '0,00',
                  amount: true,
                  error: _balanceInvalid ? l10n.commonNotAnAmount : null,
                  onChanged: (_) {
                    if (_balanceInvalid) {
                      setState(() => _balanceInvalid = false);
                    }
                  },
                  onSubmitted: (_) => _create(),
                ),
                if (_type.$1 == loanType)
                  LoanFields(
                    _loan,
                    checked: _loanChecked,
                    onChanged: () => setState(() {}),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: PcIcon(
                        PcIcons.info,
                        size: 16,
                        color: c.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        hint,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // The gap sits outside the scroll, so that a form scrolled under a
        // keyboard still stops short of the buttons.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 5,
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                flex: 7,
                child: PrimaryButton(
                  label: l10n.accountsCreate,
                  onTap: _create,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: m.navHeight == 0 ? 0 : 4),
      ],
    );
  }
}
