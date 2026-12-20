import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../settings/settings_screen.dart' show SettingsSection;
import '../shell.dart' show Destination;
import '../widgets.dart';
import '../ynab/ynab_entry.dart';
import '../ynab/ynab_screen.dart';

const starterGroups = [
  'Charges fixes',
  'Quotidien',
  'Objectifs d’épargne',
  'Loisirs',
];

enum _Step { welcome, groups, done }

/// Where the app opens once set up, when not on its start screen.
typedef SetupDone = void Function({
  Destination? destination,
  SettingsSection? section,
});

/// First launch: creates the budget on this device, with a few groups to
/// start from, or takes one over from YNAB.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final SetupDone onDone;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  var _step = _Step.welcome;
  final _removed = <String>{};

  /// Set while a YNAB budget is taken over instead.
  var _ynab = false;

  Future<void> _create() async {
    final repo = await ref.read(repositoryProvider.future);
    await repo.finishSetup([
      for (final group in starterGroups)
        if (!_removed.contains(group)) group,
    ]);
    if (mounted) setState(() => _step = _Step.done);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final width = MediaQuery.sizeOf(context).width;
    final phone = width < 600;
    final desktop = width >= 1100;
    final padX = phone ? 20.0 : 32.0;

    if (_ynab) {
      return YnabScreen(
        wide: !phone,
        setup: true,
        onExit: () => setState(() => _ynab = false),
        onOpenBudget: () => widget.onDone(destination: Destination.budget),
        onOpenBank: () => widget.onDone(destination: Destination.bank),
        onOpenDevices: () => widget.onDone(
          destination: Destination.settings,
          section: SettingsSection.devices,
        ),
      );
    }

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(phone ? 4 : 16, 12, padX, 0),
          child: Row(
            spacing: 8,
            children: [
              // Once the budget exists there is no going back to undo it.
              if (_step == _Step.groups)
                IconAction(
                  icon: const PcIcon(PcIcons.back, size: 24),
                  label: 'Retour',
                  onTap: () => setState(() => _step = _Step.welcome),
                )
              else
                const SizedBox(width: 12, height: 44),
              Expanded(
                child: Row(
                  spacing: 6,
                  children: [
                    for (final step in _Step.values)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 4,
                          decoration: BoxDecoration(
                            color: step.index <= _step.index
                                ? c.accent
                                : c.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 52,
                child: Text(
                  '${_step.index + 1} sur ${_Step.values.length}',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: c.textTertiary).amount,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          fit: phone || desktop ? FlexFit.tight : FlexFit.loose,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padX, 16, padX, 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: peculeCurve,
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: switch (_step) {
                  _Step.welcome => _Welcome(
                    onCreate: () => setState(() => _step = _Step.groups),
                    onYnab: () => setState(() => _ynab = true),
                  ),
                  _Step.groups => _Groups(
                    removed: _removed,
                    onRemove: (g) => setState(() => _removed.add(g)),
                    onRestore: () => setState(_removed.clear),
                  ),
                  _Step.done => const _Done(),
                },
              ),
            ),
          ),
        ),
        if (_step != _Step.welcome)
          Padding(
            padding: EdgeInsets.fromLTRB(padX, 12, padX, 24),
            child: PrimaryButton(
              label: _step == _Step.groups ? 'Continuer' : 'Ouvrir mon budget',
              onTap: _step == _Step.groups ? _create : () => widget.onDone(),
            ),
          ),
      ],
    );

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: desktop
            ? Row(
                children: [
                  Container(
                    width: 420,
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border(right: BorderSide(color: c.line)),
                    ),
                    child: form,
                  ),
                  const Expanded(child: _Method()),
                ],
              )
            : phone
            ? ColoredBox(color: c.surface, child: form)
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    width: 560,
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.line),
                      borderRadius: BorderRadius.circular(m.radiusLarge),
                    ),
                    child: form,
                  ),
                ),
              ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.title, [this.text]);

  final String title;
  final String? text;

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
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
        ),
        if (text != null)
          Text(
            text!,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: context.colors.textSecondary,
            ),
          ),
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onCreate, required this.onYnab});

  final VoidCallback onCreate;
  final VoidCallback onYnab;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.accent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: PcIcon(PcIcons.budget, size: 30, color: c.onAccent),
        ),
        Semantics(
          header: true,
          child: const Text(
            'Pécule',
            style: TextStyle(
              fontSize: 34,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
        ),
        Text(
          'Votre budget vit sur cet appareil. Pas de compte à créer, pas de '
          'serveur.',
          style: TextStyle(
            fontSize: 15.5,
            height: 1.45,
            color: c.textSecondary,
          ),
        ),
        Tappable(
          onTap: onCreate,
          radius: m.radiusLarge,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Row(
              spacing: 14,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.accent,
                    borderRadius: BorderRadius.circular(m.radius),
                  ),
                  child: PcIcon(PcIcons.plus, size: 24, color: c.onAccent),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      const Text(
                        'Créer un budget sur cet appareil',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Vous partez de zéro, avec quelques groupes de départ.',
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
        ),
        YnabEntry(
          title: Ynab.fromSetup,
          text: Ynab.fromSetupText,
          onTap: onYnab,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: PcIcon(PcIcons.lock, size: 16, color: c.textTertiary),
            ),
            Expanded(
              child: Text(
                'Rien ne quitte cet appareil.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: c.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Groups extends StatelessWidget {
  const _Groups({
    required this.removed,
    required this.onRemove,
    required this.onRestore,
  });

  final Set<String> removed;
  final ValueChanged<String> onRemove;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const _Title(
          'Vos groupes de départ',
          'Ils rangent vos catégories. Retirez ceux qui ne vous parlent pas\u00A0: '
              'tout se renomme et s’ajoute plus tard.',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final group in starterGroups)
              if (!removed.contains(group))
                Container(
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        group,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      IconAction(
                        icon: const PcIcon(PcIcons.x, size: 16),
                        label: 'Retirer $group',
                        size: 36,
                        onTap: () => onRemove(group),
                      ),
                    ],
                  ),
                ),
          ],
        ),
        if (removed.isNotEmpty)
          Tappable(
            onTap: onRestore,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  PcIcon(PcIcons.undo, size: 16, color: c.accentText),
                  Text(
                    'Tout remettre',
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
      ],
    );
  }
}

class _Numbered extends StatelessWidget {
  const _Numbered(this.items);

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(context.metrics.radiusLarge),
      ),
      child: Column(
        children: [
          for (final (index, (title, text)) in items.indexed)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: index == 0
                    ? null
                    : Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.accentText,
                      ).amount,
                    ),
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
                            height: 1.45,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 18,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.okBackground,
            shape: BoxShape.circle,
          ),
          child: PcIcon(PcIcons.check, size: 24, color: c.ok),
        ),
        const _Title(
          'Votre budget est prêt',
          'Trois choses à faire ensuite, dans cet ordre.',
        ),
        const _Numbered([
          (
            'Ajouter vos comptes',
            'Dans Comptes, avec leur solde d’aujourd’hui\u00A0: il devient votre '
                '«\u00A0Reste à attribuer\u00A0».',
          ),
          (
            'Créer vos catégories',
            'Dans Réglages, sous chacun de vos groupes.',
          ),
          (
            'Attribuer votre argent',
            'Dans Budget, répartissez ce qui reste à attribuer entre vos '
                'catégories.',
          ),
        ]),
      ],
    );
  }
}

class _Method extends StatelessWidget {
  const _Method();

  static const _lines = [
    (
      'Attribuer chaque euro disponible',
      'Seul l’argent déjà présent sur vos comptes reçoit une catégorie. Rien '
          'ne repose sur un revenu qui n’est pas encore arrivé.',
    ),
    (
      'Financer les vraies dépenses à l’avance',
      'Factures annuelles et réparations reçoivent un peu chaque mois\u00A0: '
          'elles cessent d’être des surprises.',
    ),
    (
      'Ajuster quand la vie s’en mêle',
      'Une catégorie dépassée\u00A0? Déplacez de l’argent depuis une autre. Le '
          'plan plie, il ne casse pas.',
    ),
    (
      'Constituer un matelas',
      'Visez de dépenser ce mois-ci ce que vous avez gagné le mois dernier, '
          'et regardez vos jours d’avance augmenter.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 72, vertical: 64),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 28,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const CapsLabel('Le fonctionnement de Pécule'),
                  Semantics(
                    header: true,
                    child: const Text(
                      'Un plan pour l’argent que vous avez, pas pour celui '
                      'que vous espérez.',
                      style: TextStyle(
                        fontSize: 26,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  for (final (index, (title, text)) in _lines.indexed)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        border: index == 0
                            ? null
                            : Border(top: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: c.accentText,
                              ).amount,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 3,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
