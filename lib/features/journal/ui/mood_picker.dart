import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:material_ui/material_ui.dart';

class MoodPicker extends StatefulWidget {
  MoodPicker({required this.value, required this.onChanged, super.key}) {
    if (value != null && (value! < 1 || value! > 5)) {
      throw ArgumentError.value(value, 'value', 'Must be from 1 through 5.');
    }
  }

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  State<MoodPicker> createState() => _MoodPickerState();
}

class _MoodPickerState extends State<MoodPicker> {
  static const _shortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveMoodIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowUp): _MoveMoodIntent(-1),
    SingleActivator(LogicalKeyboardKey.arrowRight): _MoveMoodIntent(1),
    SingleActivator(LogicalKeyboardKey.arrowDown): _MoveMoodIntent(1),
    SingleActivator(LogicalKeyboardKey.space): _SelectMoodIntent(),
  };

  late int _roving;
  late final List<FocusNode> _nodes;

  @override
  void initState() {
    super.initState();
    _roving = widget.value ?? 1;
    _nodes = List.generate(5, (index) {
      return FocusNode()..addListener(_onFocusChange);
    });
  }

  @override
  void didUpdateWidget(MoodPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_anyFocused) {
      _roving = widget.value ?? 1;
    }
  }

  bool get _anyFocused => _nodes.any((node) => node.hasFocus);

  void _onFocusChange() {
    if (!mounted) {
      return;
    }
    final focused = _nodes.indexWhere((node) => node.hasFocus);
    setState(() => _roving = focused == -1 ? widget.value ?? 1 : focused + 1);
  }

  void _move(int delta) {
    final next = (_roving - 1 + delta + 5) % 5 + 1;
    _nodes[next - 1].requestFocus();
  }

  void _selectFocused() {
    if (widget.value == _roving) {
      return;
    }
    widget.onChanged(_roving);
  }

  void _select(int mood) {
    _nodes[mood - 1].requestFocus();
    if (widget.value != mood) {
      widget.onChanged(mood);
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.removeListener(_onFocusChange);
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = desktopLayoutForWidth(constraints.maxWidth);
          final options = [
            for (var mood = 1; mood <= 5; mood++)
              _MoodOption(
                mood: mood,
                selected: widget.value == mood,
                focused: _nodes[mood - 1].hasFocus,
                focusNode: _nodes[mood - 1],
                skipTraversal: mood != _roving,
                width: wide ? 64 : null,
                onTap: () => _select(mood),
              ),
          ];
          final row = wide
              ? Row(
                  spacing: 12,
                  mainAxisSize: MainAxisSize.min,
                  children: options,
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: options,
                );
          return Shortcuts(
            shortcuts: _shortcuts,
            child: Actions(
              actions: <Type, Action<Intent>>{
                _MoveMoodIntent: CallbackAction<_MoveMoodIntent>(
                  onInvoke: (intent) {
                    _move(intent.delta);
                    return null;
                  },
                ),
                _SelectMoodIntent: CallbackAction<_SelectMoodIntent>(
                  onInvoke: (_) {
                    _selectFocused();
                    return null;
                  },
                ),
              },
              child: FocusTraversalGroup(
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: wide
                      ? Align(alignment: Alignment.centerLeft, child: row)
                      : row,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MoveMoodIntent extends Intent {
  const _MoveMoodIntent(this.delta);

  final int delta;
}

class _SelectMoodIntent extends Intent {
  const _SelectMoodIntent();
}

class _MoodOption extends StatelessWidget {
  const _MoodOption({
    required this.mood,
    required this.selected,
    required this.focused,
    required this.focusNode,
    required this.skipTraversal,
    required this.onTap,
    required this.width,
  });

  final int mood;
  final bool selected;
  final bool focused;
  final FocusNode focusNode;
  final bool skipTraversal;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caption = switch (mood) {
      1 => 'Awful',
      5 => 'Great',
      _ => null,
    };
    final label = caption == null ? '$mood' : '$mood $caption';

    return Semantics(
      container: true,
      label: label,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      onTap: onTap,
      child: Focus(
        focusNode: focusNode,
        skipTraversal: skipTraversal,
        child: GestureDetector(
          key: Key('mood-option-$mood'),
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Transform.scale(
                  scale: selected ? 1.1 : 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                      boxShadow: selected
                          ? _selectionRing(scheme)
                          : focused
                          ? _focusRing(scheme)
                          : null,
                    ),
                    child: MoodSwatch(mood: mood, size: MoodSwatchSize.large),
                  ),
                ),
                SizedBox(
                  height: 16,
                  child: caption == null
                      ? null
                      : Text(
                          caption,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

List<BoxShadow> _selectionRing(ColorScheme scheme) {
  // Painted back to front, so the surface shadow covers all but the outer
  // 2px of the onSurface shadow.
  return [
    BoxShadow(color: scheme.onSurface, spreadRadius: 5, blurRadius: 0),
    BoxShadow(color: scheme.surface, spreadRadius: 3, blurRadius: 0),
  ];
}

List<BoxShadow> _focusRing(ColorScheme scheme) {
  // Painted back to front, so the surface shadow covers all but the outer
  // 1px of the lighter onSurface shadow.
  return [
    BoxShadow(
      color: scheme.onSurface.withValues(alpha: 0.38),
      spreadRadius: 4,
      blurRadius: 0,
    ),
    BoxShadow(color: scheme.surface, spreadRadius: 3, blurRadius: 0),
  ];
}
