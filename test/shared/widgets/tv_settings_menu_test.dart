import 'package:anime_flow/shared/widgets/jelly_menu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('TV menus take focus, select with the D-pad and restore focus',
      (tester) async {
    final trigger = FocusNode();
    final first = FocusNode();
    final second = FocusNode();
    addTearDown(trigger.dispose);
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    int? selected;
    final openChanges = <bool>[];

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: JellyMenu<int>(
          tooltip: 'Playback kernel',
          useRemoteDialog: true,
          triggerBuilder: (_, open) => TextButton(
            focusNode: trigger,
            onPressed: open,
            child: const Text('Choose'),
          ),
          onOpenChanged: openChanges.add,
          onSelected: (value) => selected = value,
          menuBuilder: (_, select) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextButton(onPressed: null, child: Text('Unavailable')),
              TextButton(
                focusNode: first,
                onPressed: () => select(1),
                child: const Text('Kernel one'),
              ),
              TextButton(
                focusNode: second,
                onPressed: () => select(2),
                child: const Text('Kernel two'),
              ),
            ],
          ),
        ),
      ),
    ));

    trigger.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(first.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(second.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(trigger.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(trigger.hasPrimaryFocus, isTrue);
    expect(openChanges, [true, false, true, false]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
