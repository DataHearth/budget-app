import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/loans.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../panel.dart';

/// What is typed of the charges of a loan. An empty field is no charge.
class LoanControllers {
  LoanControllers([AccountRow? account])
    : rate = TextEditingController(
        text: switch (account?.loanRate) {
          null => '',
          final rate => _rateText(rate),
        },
      ),
      insurance = TextEditingController(text: _entry(account?.loanInsurance)),
      other = TextEditingController(text: _entry(account?.loanOther));

  final TextEditingController rate;
  final TextEditingController insurance;
  final TextEditingController other;

  static String _entry(int? cents) => cents == null ? '' : entryCents(cents);

  /// `5,9` for 5900.
  static String _rateText(int rate) {
    final decimals = '${rate % 1000}'
        .padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    final separator = entryCents(1).contains(',') ? ',' : '.';
    return decimals.isEmpty
        ? '${rate ~/ 1000}'
        : '${rate ~/ 1000}$separator$decimals';
  }

  static bool _blank(TextEditingController field) => field.text.trim().isEmpty;

  bool get rateValid => _blank(rate) || parseRate(rate.text) != null;

  bool get insuranceValid =>
      _blank(insurance) || parseCents(insurance.text) != null;

  bool get otherValid => _blank(other) || parseSignedCents(other.text) != null;

  bool get valid => rateValid && insuranceValid && otherValid;

  LoanTerms get terms => (
    rate: parseRate(rate.text),
    insurance: parseCents(insurance.text),
    other: parseSignedCents(other.text),
  );

  void dispose() {
    rate.dispose();
    insurance.dispose();
    other.dispose();
  }
}

/// The rate, the insurance and the other charges of a loan. With [checked],
/// says what cannot be read.
class LoanFields extends StatelessWidget {
  const LoanFields(
    this.fields, {
    super.key,
    required this.checked,
    required this.onChanged,
    this.autofocus = false,
  });

  final LoanControllers fields;
  final bool checked;
  final VoidCallback onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        LabeledField(
          label: l10n.accountsLoanRate,
          controller: fields.rate,
          hint: '0',
          amount: true,
          autofocus: autofocus,
          error: checked && !fields.rateValid
              ? l10n.accountsLoanRateInvalid
              : null,
          onChanged: (_) => onChanged(),
        ),
        LabeledField(
          label: l10n.accountsLoanInsurance,
          controller: fields.insurance,
          hint: entryCents(0),
          amount: true,
          error: checked && !fields.insuranceValid
              ? l10n.commonNotAnAmount
              : null,
          onChanged: (_) => onChanged(),
        ),
        LabeledField(
          label: l10n.accountsLoanOther,
          controller: fields.other,
          hint: entryCents(0),
          amount: true,
          error: checked && !fields.otherValid ? l10n.commonNotAnAmount : null,
          onChanged: (_) => onChanged(),
        ),
        Text(
          l10n.accountsLoanHint,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.4,
            color: context.colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Changes what the loan [account] is charged each month.
Future<void> showLoanTerms(BuildContext context, AccountRow account) =>
    showPanel(context, (_) => _LoanTermsPanel(account));

class _LoanTermsPanel extends ConsumerStatefulWidget {
  const _LoanTermsPanel(this.account);

  final AccountRow account;

  @override
  ConsumerState<_LoanTermsPanel> createState() => _LoanTermsPanelState();
}

class _LoanTermsPanelState extends ConsumerState<_LoanTermsPanel> {
  late final _fields = LoanControllers(widget.account);
  var _checked = false;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _checked = true);
    if (!_fields.valid) return;
    final repo = await ref.read(repositoryProvider.future);
    await repo.setLoanTerms(
      widget.account,
      _fields.terms,
      today: ref.read(todayProvider),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeader(
          title: l10n.accountsLoanTerms,
          subtitle: widget.account.name,
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: LoanFields(
              _fields,
              checked: _checked,
              autofocus: true,
              onChanged: () => setState(() {}),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l10n.commonCancel,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: PrimaryButton(label: l10n.commonSave, onTap: _save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
