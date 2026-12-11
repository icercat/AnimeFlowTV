import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Settings columns use up/down between rows and left/right within a row.
class TvSettingsTraversalPolicy extends ReadingOrderTraversalPolicy {
  @override
  bool inDirection(FocusNode currentNode, TraversalDirection direction) {
    if (direction != TraversalDirection.left &&
        direction != TraversalDirection.right) {
      return super.inDirection(currentNode, direction);
    }
    final origin = currentNode.context;
    if (origin == null || !origin.mounted) return false;
    final from = currentNode.rect;
    final toRight = direction == TraversalDirection.right;
    FocusNode? nearest;
    var distance = double.infinity;
    for (final target in currentNode.nearestScope?.traversalDescendants ??
        const <FocusNode>[]) {
      if (target == currentNode || target is FocusScopeNode) continue;
      final box = target.context?.findRenderObject();
      if (box is! RenderBox || !box.hasSize || box.size.isEmpty) continue;
      final rect = target.rect;
      if ((rect.center.dy - from.center.dy).abs() >
          math.min(rect.height, from.height) / 2) {
        continue;
      }
      final gap = toRight ? rect.left - from.right : from.left - rect.right;
      if (gap >= -1 && gap < distance) {
        nearest = target;
        distance = gap;
      }
    }
    if (nearest == null) return false;
    requestFocusCallback(nearest);
    return true;
  }
}

/// Keeps directional navigation within a region until it reaches an edge.
class TvFocusZone extends StatelessWidget {
  const TvFocusZone({
    super.key,
    required this.node,
    required this.exits,
    required this.child,
    this.directExits = const {},
  });

  final FocusScopeNode node;
  final Map<TraversalDirection, VoidCallback> exits;
  final Widget child;
  final Set<TraversalDirection> directExits;

  static void focus(FocusScopeNode scope) {
    var target = scope.focusedChild;
    while (target is FocusScopeNode) {
      target = target.focusedChild;
    }
    target ??= scope.traversalDescendants
        .where((node) => node is! FocusScopeNode)
        .firstOrNull;
    if (target == null) {
      scope.requestFocus();
    } else {
      FocusTraversalPolicy.defaultTraversalRequestFocusCallback(target);
    }
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
      LogicalKeyboardKey.arrowRight => TraversalDirection.right,
      LogicalKeyboardKey.arrowUp => TraversalDirection.up,
      LogicalKeyboardKey.arrowDown => TraversalDirection.down,
      _ => null,
    };
    final exit = exits[direction];
    if (direction == null || exit == null) return KeyEventResult.ignored;
    final current = FocusManager.instance.primaryFocus;
    if (current?.context?.findAncestorWidgetOfExactType<EditableText>() !=
        null) {
      return KeyEventResult.ignored;
    }
    if (directExits.contains(direction) ||
        current == null ||
        !current.focusInDirection(direction)) {
      exit();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => FocusScope(
        node: node,
        child: Focus(
          canRequestFocus: false,
          onKeyEvent: _handleKey,
          child: child,
        ),
      );
}

class TvContentEntry extends InheritedWidget {
  const TvContentEntry({super.key, required this.node, required super.child});

  final FocusNode node;

  static FocusNode? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TvContentEntry>()?.node;

  @override
  bool updateShouldNotify(TvContentEntry oldWidget) => node != oldWidget.node;
}

class TvNavigationButton extends StatelessWidget {
  const TvNavigationButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = false,
    this.alignment = Alignment.center,
    this.focusNode,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool selected;
  final AlignmentGeometry alignment;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = ButtonStyle(
      alignment: alignment,
      minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
      padding:
          const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return colors.primary;
        return selected ? colors.secondaryContainer : Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return colors.onPrimary;
        return selected ? colors.onSecondaryContainer : colors.onSurface;
      }),
    );
    return Semantics(
      selected: selected ? true : null,
      child: TextButton(
        focusNode: focusNode,
        style: style,
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 8)
            ],
            Flexible(
                child:
                    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
