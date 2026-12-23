import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../budget/stored_names.dart';
import '../../data/budget_repository.dart';
import '../../data/database.dart';
import '../../l10n/l10n.dart';
import '../../theme/pecule_theme.dart';
import '../icons.dart';
import '../labels.dart';
import '../panel.dart';
import '../widgets.dart';

/// Groups and categories of the budget: created, renamed in place,
/// reordered by their handles, moved between groups, hidden and deleted.
class CategoriesSection extends ConsumerStatefulWidget {
  const CategoriesSection({
    super.key,
    required this.wide,
    required this.touch,
    required this.padding,
    this.header,
  });

  final bool wide;

  /// Dragging a handle needs a long press, so that a swipe still scrolls.
  final bool touch;
  final EdgeInsets padding;

  /// Shown above the tools, inside the scrolling list.
  final Widget? header;

  @override
  ConsumerState<CategoriesSection> createState() => _CategoriesSectionState();
}

class _CategoriesSectionState extends ConsumerState<CategoriesSection> {
  /// The row just created, whose name is selected so typing replaces it.
  String? _fresh;
  var _hiddenOpen = false;

  Future<void> _repo(
    Future<void> Function(BudgetRepository repo) action,
  ) async => action(await ref.read(repositoryProvider.future));

  Future<void> _addGroup(List<GroupRow> groups) async {
    final repo = await ref.read(repositoryProvider.future);
    final id = await repo.createGroup(
      l10n.settingsNewGroup,
      position: _after(groups.map((g) => g.position)),
    );
    if (mounted) setState(() => _fresh = id);
  }

  Future<void> _addCategory(GroupRow group, List<CategoryRow> inGroup) async {
    final repo = await ref.read(repositoryProvider.future);
    final id = await repo.createCategory(
      l10n.settingsNewCategory,
      groupId: group.id,
      position: _after(inGroup.map((c) => c.position)),
    );
    if (mounted) setState(() => _fresh = id);
  }

  Future<void> _deleteCategory(CategoryRow category) async {
    final confirmed = await confirmPanel(
      context,
      title: l10n.settingsDeleteTitle(category.name),
      text: l10n.settingsDeleteCategoryText,
    );
    if (!confirmed) return;
    await (await ref.read(repositoryProvider.future)).deleteCategory(category);
  }

  Future<void> _deleteGroup(GroupRow group, List<CategoryRow> inGroup) async {
    final confirmed = await confirmPanel(
      context,
      title: l10n.settingsDeleteTitle(groupLabel(group)),
      text: l10n.settingsDeleteGroupText(inGroup.length),
    );
    if (!confirmed) return;
    await (await ref.read(repositoryProvider.future))
        .deleteGroup(group, inGroup);
  }

  void _move(CategoryRow category, List<GroupRow> groups) {
    showPicker<String>(
      context,
      title: l10n.settingsMoveTitle(category.name),
      options: [for (final g in groups) PickOption(g.id, groupLabel(g))],
      selected: category.groupId ?? '',
      onPick: (id) async {
        final group = groups.firstWhere((g) => g.id == id);
        await (await ref.read(repositoryProvider.future))
            .moveCategory(category, group);
      },
    );
  }

  static int _after(Iterable<int> positions) =>
      positions.fold(-1, (max, p) => p > max ? p : max) + 1;

  static List<T> _moved<T>(List<T> list, int from, int to) {
    final out = [...list];
    final item = out.removeAt(from);
    out.insert(to, item);
    return out;
  }

  Widget _grip(int index, String what) {
    final c = context.colors;
    final handle = Semantics(
      container: true,
      label: l10n.settingsReorderAria(what),
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: SizedBox(
          width: 28,
          height: 44,
          child: Center(
            child: PcIcon(PcIcons.grip, size: 18, color: c.textTertiary),
          ),
        ),
      ),
    );
    return widget.touch
        ? ReorderableDelayedDragStartListener(index: index, child: handle)
        : ReorderableDragStartListener(index: index, child: handle);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = context.metrics;
    final data = ref.watch(budgetDataProvider).value;
    if (data == null) return const SizedBox();
    final month = ref.watch(monthProvider);
    final groups = data.groups.where((g) => !g.deleted).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    List<CategoryRow> of(GroupRow group) =>
        data.categories
            .where((c) => c.groupId == group.id && !c.deleted && !c.hidden)
            .toList()
          ..sort((a, b) => a.position.compareTo(b.position));
    final hidden = data.categories.where((c) => c.hidden && !c.deleted).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    Widget categoryRow(CategoryRow category, int index, bool last) {
      return Container(
        key: ValueKey(category.id),
        constraints: BoxConstraints(minHeight: m.controlHeight + 8),
        padding: const EdgeInsets.only(left: 4, right: 4),
        decoration: BoxDecoration(
          color: c.surface,
          border: last ? null : Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          spacing: 2,
          children: [
            _grip(index, category.name),
            Expanded(
              child: _NameField(
                key: ValueKey('name-${category.id}'),
                name: category.name,
                label: l10n.commonCategoryName,
                fresh: category.id == _fresh,
                style: const TextStyle(fontSize: 14.5),
                onRename: (name) async =>
                    (await ref.read(repositoryProvider.future))
                        .renameCategory(category, name),
              ),
            ),
            if (widget.wide)
              SizedBox(
                width: 210,
                child: Text(
                  goalText(category, month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.textTertiary),
                ),
              ),
            IconAction(
              icon: const PcIcon(PcIcons.swap),
              label: l10n.settingsMoveAria(category.name),
              size: m.controlHeight,
              onTap: () => _move(category, groups),
            ),
            IconAction(
              icon: const PcIcon(PcIcons.eye),
              label: l10n.settingsHideAria(category.name),
              size: m.controlHeight,
              onTap: () => _repo((r) => r.setCategoryHidden(category, true)),
            ),
            IconAction(
              icon: const PcIcon(PcIcons.trash),
              label: l10n.settingsDeleteAria(category.name),
              size: m.controlHeight,
              onTap: () => _deleteCategory(category),
            ),
          ],
        ),
      );
    }

    Widget groupCard(GroupRow group, int index) {
      final inGroup = of(group);
      return Padding(
        key: ValueKey(group.id),
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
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
                constraints: BoxConstraints(minHeight: m.controlHeight + 8),
                padding: const EdgeInsets.only(left: 4, right: 4),
                child: Row(
                  spacing: 4,
                  children: [
                    _grip(index, groupLabel(group)),
                    Expanded(
                      child: _NameField(
                        key: ValueKey('name-${group.id}'),
                        name: groupLabel(group),
                        label: l10n.settingsGroupName,
                        fresh: group.id == _fresh,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: c.textSecondary,
                        ),
                        onRename: (name) async =>
                            (await ref.read(repositoryProvider.future))
                                .renameGroup(group, name),
                      ),
                    ),
                    Text(
                      '${inGroup.length}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: c.textTertiary,
                      ).amount,
                    ),
                    IconAction(
                      icon: const PcIcon(PcIcons.plus),
                      label: l10n.settingsAddIn(groupLabel(group)),
                      size: m.controlHeight,
                      onTap: () => _addCategory(group, inGroup),
                    ),
                    IconAction(
                      icon: const PcIcon(PcIcons.trash),
                      label: l10n.settingsDeleteGroupAria(groupLabel(group)),
                      size: m.controlHeight,
                      onTap: () => _deleteGroup(group, inGroup),
                    ),
                  ],
                ),
              ),
              if (inGroup.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    l10n.settingsEmptyGroup,
                    style: TextStyle(fontSize: 13, color: c.textTertiary),
                  ),
                )
              else
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) => _repo(
                    (r) => r.reorderCategories(_moved(inGroup, from, to)),
                  ),
                  children: [
                    for (final (i, category) in inGroup.indexed)
                      categoryRow(category, i, i == inGroup.length - 1),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    final tools = Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ?widget.header,
          LayoutBuilder(
            builder: (context, constraints) {
              final buttons = [
                _AddChip(
                  label: l10n.commonGroup,
                  filled: false,
                  onTap: () => _addGroup(groups),
                ),
                if (groups.isNotEmpty)
                  _AddChip(
                    label: l10n.commonCategory,
                    filled: true,
                    onTap: () => _addCategory(groups.first, of(groups.first)),
                  ),
              ];
              final hint = Text(
                groups.isEmpty
                    ? l10n.settingsFirstGroup
                    : widget.touch
                    ? l10n.settingsDragTouch
                    : l10n.settingsDragPointer,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: c.textTertiary,
                ),
              );
              // The hint takes the end of the buttons' line while it keeps
              // some 160 pixels there, as in the design; below them on a
              // phone.
              if (constraints.maxWidth >= 420) {
                return Row(
                  spacing: 8,
                  children: [
                    ...buttons,
                    Expanded(child: hint),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Row(spacing: 8, children: buttons),
                  hint,
                ],
              );
            },
          ),
        ],
      ),
    );

    final hiddenSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Tappable(
          onTap: () => setState(() => _hiddenOpen = !_hiddenOpen),
          selected: _hiddenOpen,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              spacing: 8,
              children: [
                AnimatedRotation(
                  turns: _hiddenOpen ? 0 : -0.25,
                  duration: const Duration(milliseconds: 200),
                  child: PcIcon(
                    PcIcons.chevD,
                    size: 16,
                    color: c.textSecondary,
                  ),
                ),
                Text(
                  l10n.settingsHidden,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                Text(
                  '${hidden.length}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: c.textTertiary,
                  ).amount,
                ),
              ],
            ),
          ),
        ),
        Fold(
          open: _hiddenOpen,
          child: Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(m.radiusLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final category in hidden)
                  Container(
                    constraints: BoxConstraints(minHeight: m.controlHeight + 8),
                    padding: const EdgeInsets.only(left: 14, right: 8),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.line)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Text(
                            category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        Tappable(
                          semanticLabel: l10n.settingsShowAria(category.name),
                          onTap: () => _repo(
                            (r) => r.setCategoryHidden(category, false),
                          ),
                          child: ExcludeSemantics(
                            child: Container(
                              constraints: BoxConstraints(
                                minHeight: m.controlHeight - 8,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                l10n.commonShow,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: c.accentText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Text(
                    l10n.settingsHiddenNote,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: c.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return ReorderableListView(
      padding: widget.padding,
      buildDefaultDragHandles: false,
      header: tools,
      footer: hiddenSection,
      onReorderItem: (from, to) =>
          _repo((r) => r.reorderGroups(_moved(groups, from, to))),
      children: [for (final (i, group) in groups.indexed) groupCard(group, i)],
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
            vertical: 10,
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
      label: l10n.settingsAddAria(label),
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
