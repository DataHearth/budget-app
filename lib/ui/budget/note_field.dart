import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/budget_repository.dart';
import '../panel.dart';

/// A free text, written down when the field loses focus or goes away: one
/// action per edit rather than one per key.
class NoteField extends ConsumerStatefulWidget {
  const NoteField({
    super.key,
    required this.label,
    required this.name,
    required this.hint,
    required this.initial,
    required this.onSave,
    this.fontSize = 15,
  });

  final Widget label;

  /// What [label] says, read aloud as the field's name.
  final String name;

  /// Shown while the field is empty.
  final String hint;
  final String initial;
  final Future<void> Function(BudgetRepository repo, String text) onSave;
  final double fontSize;

  @override
  ConsumerState<NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends ConsumerState<NoteField> {
  late final _text = TextEditingController(text: widget.initial);
  final _focus = FocusNode();
  late String _saved = widget.initial;

  // Read while the widget is alive: saving on dispose cannot use ref.
  late final Future<BudgetRepository> _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(repositoryProvider.future);
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
  }

  void _save() {
    final text = _text.text;
    if (text == _saved) return;
    _saved = text;
    _repo.then((repo) => widget.onSave(repo, text));
  }

  @override
  void dispose() {
    _save();
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(child: widget.label),
        Semantics(
          label: widget.name,
          child: TextField(
            controller: _text,
            focusNode: _focus,
            minLines: 3,
            maxLines: 8,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(fontSize: widget.fontSize),
            decoration: fieldDecoration(context, hint: widget.hint),
            onTapOutside: (_) => _focus.unfocus(),
          ),
        ),
      ],
    );
  }
}
