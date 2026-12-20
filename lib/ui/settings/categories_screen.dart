import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../widgets.dart';

/// Groups and categories of the budget: created here, renamed in place.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key, required this.wide});

  final bool wide;

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  /// The row just created, whose name is selected so typing replaces it.
  String? _fresh;

  Future<void> _addGroup(List<GroupRow> groups) async {
    final repo = await ref.read(repositoryProvider.future);
    final id = await repo.createGroup(
      'Nouveau groupe',
      position: _after(groups.map((g) => g.position)),
    );
    if (mounted) setState(() => _fresh = id);
  }

  Future<void> _addCategory(GroupRow group, List<CategoryRow> inGroup) async {
    final repo = await ref.read(repositoryProvider.future);
    final id = await repo.createCategory(
      'Nouvelle catégorie',
      groupId: group.id,
      position: _after(inGroup.map((c) => c.position)),
    );
    if (mounted) setState(() => _fresh = id);
  }

  static int _after(Iterable<int> positions) =>
      positions.fold(-1, (max, p) => p > max ? p : max) + 1;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final groups = data.groups.where((g) => !g.deleted).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    List<CategoryRow> of(GroupRow group) =>
        data.categories
            .where((c) => c.groupId == group.id && !c.deleted)
            .toList()
          ..sort((a, b) => a.position.compareTo(b.position));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          widget.wide ? 20 : 16,
          widget.wide ? 20 : 18,
          widget.wide ? 20 : 16,
          24,
        ),
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Catégories',
                      style: TextStyle(
                        fontSize: widget.wide ? 18 : 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      _AddChip(
                        label: 'Groupe',
                        filled: false,
                        onTap: () => _addGroup(groups),
                      ),
                      if (groups.isNotEmpty)
                        _AddChip(
                          label: 'Catégorie',
                          filled: true,
                          onTap: () =>
                              _addCategory(groups.first, of(groups.first)),
                        ),
                    ],
                  ),
                  Text(
                    groups.isEmpty
                        ? 'Commencez par un groupe, par exemple «\u00A0Charges '
                              'fixes\u00A0», puis ajoutez-y vos catégories.'
                        : 'Touchez un nom pour le modifier. Le «\u00A0+\u00A0» '
                              'd’un groupe y ajoute une catégorie.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textTertiary,
                    ),
                  ),
                  for (final group in groups)
                    Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border.all(color: c.line),
                        borderRadius: BorderRadius.circular(m.radiusLarge),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            color: c.surfaceMuted,
                            padding: const EdgeInsets.only(left: 6, right: 2),
                            child: Row(
                              spacing: 6,
                              children: [
                                Expanded(
                                  child: _NameField(
                                    key: ValueKey(group.id),
                                    name: group.name,
                                    label: 'Nom du groupe',
                                    fresh: group.id == _fresh,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                      color: c.textSecondary,
                                    ),
                                    onRename: (name) async => (await ref.read(
                                      repositoryProvider.future,
                                    )).renameGroup(group, name),
                                  ),
                                ),
                                Text(
                                  '${of(group).length}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: c.textTertiary,
                                  ).amount,
                                ),
                                IconAction(
                                  icon: const PcIcon(PcIcons.plus),
                                  label:
                                      'Ajouter une catégorie dans ${group.name}',
                                  onTap: () => _addCategory(group, of(group)),
                                ),
                              ],
                            ),
                          ),
                          if (of(group).isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                'Aucune catégorie dans ce groupe.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: c.textTertiary,
                                ),
                              ),
                            ),
                          for (final category in of(group))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border(top: BorderSide(color: c.line)),
                              ),
                              child: _NameField(
                                key: ValueKey(category.id),
                                name: category.name,
                                label: 'Nom de la catégorie',
                                fresh: category.id == _fresh,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                                onRename: (name) async =>
                                    (await ref.read(repositoryProvider.future))
                                        .renameCategory(category, name),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A name edited where it stands; the change is saved when the field is
/// submitted or left.
class _NameField extends StatefulWidget {
  const _NameField({
    super.key,
    required this.name,
    required this.label,
    required this.fresh,
    required this.style,
    required this.onRename,
  });

  final String name;
  final String label;
  final bool fresh;
  final TextStyle style;
  final Future<void> Function(String name) onRename;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final _controller = TextEditingController(text: widget.name);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
    if (widget.fresh) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.name.length,
      );
    }
  }

  @override
  void didUpdateWidget(_NameField old) {
    super.didUpdateWidget(old);
    // An undo, or later another device, can rename the row under the field.
    if (widget.name != old.name && !_focus.hasFocus) {
      _controller.text = widget.name;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      _controller.text = widget.name;
    } else if (name != widget.name) {
      widget.onRename(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(context.metrics.radius);
    return Semantics(
      label: widget.label,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        autofocus: widget.fresh,
        onSubmitted: (_) => _focus.unfocus(),
        textCapitalization: TextCapitalization.sentences,
        style: widget.style,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: c.accent, width: 2),
          ),
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final fg = filled ? c.onAccent : c.text;
    return Semantics(
      label: 'Ajouter\u00A0: $label',
      button: true,
      child: Material(
        color: filled ? c.accent : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(m.radius),
          side: filled ? BorderSide.none : BorderSide(color: c.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(m.radius),
          child: Container(
            constraints: BoxConstraints(minHeight: m.controlHeight),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  PcIcon(PcIcons.plus, size: 16, color: fg),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
