import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/money.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../panel.dart';
import '../widgets.dart';

/// What the user picks, and the family the budget puts it in.
const accountTypes = <(String type, String kind)>[
  ('Compte courant', 'cash'),
  ('Épargne', 'cash'),
  ('Espèces', 'cash'),
  ('Carte de crédit', 'credit'),
  ('Placement', 'tracking'),
  ('Prêt', 'tracking'),
];

Future<void> showAddAccount(BuildContext context) {
  return showPanel(context, (_) => const _AddAccountPanel());
}

class _AddAccountPanel extends ConsumerStatefulWidget {
  const _AddAccountPanel();

  @override
  ConsumerState<_AddAccountPanel> createState() => _AddAccountPanelState();
}

class _AddAccountPanelState extends ConsumerState<_AddAccountPanel> {
  final _name = TextEditingController();
  final _balance = TextEditingController();
  var _type = accountTypes.first;
  var _nameMissing = false;
  var _balanceInvalid = false;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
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
    });
    if (name.isEmpty || typed == null) return;
    final (type, kind) = _type;
    // What is owed is typed as a plain number; it is a debt all the same.
    final owed = kind == 'credit' || type == 'Prêt';
    final repo = await ref.read(repositoryProvider.future);
    await repo.createAccount(
      name,
      kind: kind,
      type: type,
      balance: owed ? -typed.abs() : typed,
      today: ref.read(todayProvider),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final hint = switch (_type.$2) {
      'cash' => 'Compté dans le budget\u00A0: son solde s’ajoute au «\u00A0Reste à attribuer\u00A0».',
      'credit' => 'Compté dans le budget. Saisissez ce que vous devez aujourd’hui\u00A0: ce sera une dette.',
      _ => 'Suivi seulement\u00A0: visible dans votre patrimoine net, jamais dans le budget.',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PanelHeader(title: 'Ajouter un compte'),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                LabeledField(
                  label: 'Nom',
                  controller: _name,
                  hint: 'Compte joint',
                  autofocus: true,
                  error: _nameMissing ? 'Donnez un nom au compte.' : null,
                  onChanged: (_) {
                    if (_nameMissing) setState(() => _nameMissing = false);
                  },
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text(
                      'Type',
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
                          _TypeChip(
                            label: type.$1,
                            selected: type == _type,
                            onTap: () => setState(() => _type = type),
                          ),
                      ],
                    ),
                  ],
                ),
                LabeledField(
                  label: 'Solde aujourd’hui',
                  controller: _balance,
                  hint: '0,00',
                  amount: true,
                  error: _balanceInvalid ? 'Ce n’est pas un montant.' : null,
                  onChanged: (_) {
                    if (_balanceInvalid) {
                      setState(() => _balanceInvalid = false);
                    }
                  },
                  onSubmitted: (_) => _create(),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 5,
                child: SecondaryButton(
                  label: 'Annuler',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                flex: 7,
                child: PrimaryButton(label: 'Créer le compte', onTap: _create),
              ),
            ],
          ),
        ),
        SizedBox(height: m.navHeight == 0 ? 0 : 4),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tappable(
      onTap: onTap,
      radius: 999,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: BoxConstraints(minHeight: context.metrics.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : null,
          border: Border.all(
            color: selected ? c.accent : c.line,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: selected ? c.accentText : c.text,
            ),
          ),
        ),
      ),
    );
  }
}
