import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../providers/dictation_providers.dart';
import '../../providers/entry_providers.dart';
import '../../services/dictation_service.dart';
import '../../util/date_format.dart';
import '../../util/quick_add_parser.dart';
import '../theme/soft_box.dart';
import '../theme/soft_theme.dart';
import 'entry_actions.dart';

/// The bar for jotting something down.
///
/// A day or time in the text ("call mum tomorrow 3pm") is understood, shown as
/// a chip while typing, and used when you add it. Tap the chip's cross to add
/// the text exactly as typed instead.
class QuickAddBar extends ConsumerStatefulWidget {
  const QuickAddBar({
    super.key,
    this.collectionId,
    this.plannedDate,
    this.onAdded,
  });

  /// When set, new entries are linked to this collection.
  final int? collectionId;

  /// When set, new entries are planned for this (future) day rather than
  /// logged on the current one.
  final DateTime? plannedDate;

  /// Called with the new entry's id, so a list can bring it into view.
  final ValueChanged<int>? onAdded;

  @override
  ConsumerState<QuickAddBar> createState() => _QuickAddBarState();
}

class _QuickAddBarState extends ConsumerState<QuickAddBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  EntryType _type = EntryType.task;

  /// Whether the microphone is listening, and what was in the field before
  /// it started, so spoken words are added after it and replaced as they are
  /// refined.
  bool _listening = false;
  String _textBeforeDictation = '';

  static const _icons = {
    EntryType.task: Icons.check_box_outlined,
    EntryType.event: Icons.circle_outlined,
    EntryType.note: Icons.notes_outlined,
  };

  static const _labels = {
    EntryType.task: 'Task',
    EntryType.event: 'Event',
    EntryType.note: 'Note',
  };

  /// Set while the bar is going away, so a late word or the end of listening
  /// doesn't try to redraw it.
  bool _closing = false;

  /// Read once, because a widget can't use `ref` while it is being removed.
  late final DictationService _dictation = ref.read(dictationServiceProvider);

  @override
  void dispose() {
    _closing = true;
    if (_listening) _dictation.stop();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _toggleDictation() async {
    final dictation = _dictation;
    if (_listening) {
      await dictation.stop();
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    _textBeforeDictation = _controller.text.trim();
    setState(() => _listening = true);
    await dictation.start(
      onText: (words) {
        if (!mounted || _closing) return;
        final joined = [
          if (_textBeforeDictation.isNotEmpty) _textBeforeDictation,
          if (words.isNotEmpty) words,
        ].join(' ');
        setState(() {
          // A new phrase starts being understood again.
          _ignoreParse = false;
          _controller.value = TextEditingValue(
            text: joined,
            selection: TextSelection.collapsed(offset: joined.length),
          );
        });
      },
      onDone: () {
        if (mounted && !_closing) setState(() => _listening = false);
      },
      onError: (message) {
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        if (mounted && !_closing) setState(() => _listening = false);
      },
    );
  }

  void _cycleType() {
    setState(() {
      _type = EntryType.values[(_type.index + 1) % EntryType.values.length];
    });
  }

  /// Whether to take "tomorrow", "3pm" and so on literally for this entry.
  var _ignoreParse = false;

  /// What the text says about a day or time, or null if nothing (or if the
  /// user chose to add it as typed).
  QuickAddParse? get _parse {
    if (_ignoreParse) return null;
    final parsed = parseQuickAdd(
      _controller.text,
      now: DateTime.now(),
      defaultDay: widget.plannedDate,
    );
    return parsed.hasSchedule ? parsed : null;
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final parse = _parse;
    final today = dateOnly(DateTime.now());
    final viewed = widget.plannedDate == null
        ? today
        : dateOnly(widget.plannedDate!);

    var plannedDate = widget.plannedDate;
    DateTime? timestamp;
    if (parse != null) {
      timestamp = parse.time;
      // A time fixes the day by itself; a bare day plans it, unless it is
      // today, which is simply where things are logged.
      plannedDate = parse.time != null || isSameDay(parse.day!, today)
          ? null
          : parse.day;
    }
    final content = parse?.content ?? text;

    final messenger = ScaffoldMessenger.maybeOf(context);
    final repo = ref.read(entryRepositoryProvider);
    final id = await repo.createEntry(
      content: content,
      type: _type,
      timestamp: timestamp,
      collectionId: widget.collectionId,
      plannedDate: plannedDate,
    );

    _controller.clear();
    _ignoreParse = false;
    _focusNode.requestFocus();
    setState(() {});
    widget.onAdded?.call(id);

    // If it went to another day it has left this list, so say where it went.
    if (parse != null && !isSameDay(parse.day!, viewed)) {
      showUndoSnackBar(
        messenger,
        'Added \u201c$content\u201d \u00b7 ${parse.describe()}',
        () => repo.deleteEntry(id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final parse = _parse;

    final palette = softOf(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        child: Material(
          elevation: 0,
          color: palette.boxes[2],
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: softShapes[2],
            side: BorderSide(
              color: palette.line.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (parse != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 4),
                    child: InputChip(
                      key: const Key('quickAddPreview'),
                      avatar: Icon(
                        parse.time != null ? Icons.schedule : Icons.event,
                        size: 18,
                      ),
                      label: Text(parse.describe()),
                      deleteButtonTooltipMessage: 'Add as typed',
                      onDeleted: () => setState(() => _ignoreParse = true),
                    ),
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: _labels[_type],
                      icon: Icon(_icons[_type]),
                      onPressed: _cycleType,
                    ),
                    Expanded(
                      child: TextField(
                        key: Key('quickAddField_${widget.collectionId}'),
                        controller: _controller,
                        focusNode: _focusNode,
                        decoration: const InputDecoration(
                          hintText: 'Quick add...',
                          // The box around the bar is the fill; a fill here
                          // would show square corners inside it.
                          filled: false,
                          border: InputBorder.none,
                        ),
                        textInputAction: TextInputAction.done,
                        onChanged: (value) => setState(() {
                          // Starting over means starting to be understood again.
                          if (value.trim().isEmpty) _ignoreParse = false;
                        }),
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                    if (ref.watch(dictationServiceProvider).isSupported)
                      IconButton(
                        key: const Key('quickAddDictate'),
                        icon: Icon(_listening ? Icons.stop : Icons.mic_none),
                        tooltip: _listening
                            ? 'Stop dictating'
                            : 'Dictate (stays on this device)',
                        onPressed: _toggleDictation,
                      ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: 'Add',
                      onPressed: _submit,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
