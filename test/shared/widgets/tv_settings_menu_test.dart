import 'package:anime_flow/shared/widgets/jelly_menu.dart';
import 'package:anime_flow/shared/widgets/tv_controls.dart';
import 'package:anime_flow/shared/widgets/tv_navigation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  testWidgets('TV popup scrolls to off-screen options and accepts null',
      (tester) async {
    var confirmed = false;
    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: JellyMenu<int?>(
            useRemoteDialog: true,
            tooltip: 'Playback speed',
            trigger: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('1.0x'),
            ),
            onSelected: (value) {
              expect(value, isNull);
              confirmed = true;
            },
            menuBuilder: (_, select) => SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < 12; i++)
                    MenuItemButton(
                      onPressed: () => select(i == 11 ? null : i),
                      child: Text('Speed $i'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final trigger = FocusManager.instance.primaryFocus;
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);

    for (var i = 0; i < 11; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.pixels, greaterThan(0));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
    expect(FocusManager.instance.primaryFocus, same(trigger));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TV popup keeps route overrides and focuses replacement pages',
      (tester) async {
    final player = Provider<String>((ref) => 'root player', dependencies: []);
    final trigger = FocusNode();
    final submenu = FocusNode();
    addTearDown(trigger.dispose);
    addTearDown(submenu.dispose);

    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: ProviderScope(
          overrides: [player.overrideWithValue('current player')],
          child: Builder(builder: (context) {
            return Scaffold(
              body: TextButton(
                focusNode: trigger,
                onPressed: () => showTvAwareDialog<void>(
                  context: context,
                  useTvFocus: true,
                  builder: (context) {
                    var expanded = false;
                    return Dialog(
                      child: StatefulBuilder(builder: (context, update) {
                        return expanded
                            ? TextButton(
                                focusNode: submenu,
                                onPressed: () => showTvAwareDialog<void>(
                                  context: context,
                                  useTvFocus: true,
                                  builder: (context) => AlertDialog(
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Close nested'),
                                      ),
                                    ],
                                  ),
                                ),
                                child: const Text('Open nested'),
                              )
                            : Consumer(builder: (context, ref, child) {
                                return TextButton(
                                  onPressed: () =>
                                      update(() => expanded = true),
                                  child: Text(ref.watch(player)),
                                );
                              });
                      }),
                    );
                  },
                ),
                child: const Text('Open player menu'),
              ),
            );
          }),
        ),
      ),
    ));

    trigger.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('current player'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(submenu.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('Close nested'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(submenu.hasPrimaryFocus, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(trigger.hasPrimaryFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('TV settings toggle once and right stops at the edge',
      (tester) async {
    final scope = FocusScopeNode();
    final left = FocusNode();
    final right = FocusNode();
    final lowerRight = FocusNode();
    addTearDown(scope.dispose);
    addTearDown(left.dispose);
    addTearDown(right.dispose);
    addTearDown(lowerRight.dispose);
    final changes = <bool>[];
    var enabled = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TvFocusZone(
          node: scope,
          exits: {TraversalDirection.right: () {}},
          child: FocusTraversalGroup(
            policy: TvSettingsTraversalPolicy(),
            child: StatefulBuilder(builder: (context, setState) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TvSwitchTile(
                    title: const Text('Auto next'),
                    value: enabled,
                    onChanged: (value) {
                      changes.add(value);
                      setState(() => enabled = value);
                    },
                  ),
                  Row(
                    children: [
                      TextButton(
                        focusNode: left,
                        onPressed: () {},
                        child: const Text('Left'),
                      ),
                      TextButton(
                        focusNode: right,
                        onPressed: () {},
                        child: const Text('Right'),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      focusNode: lowerRight,
                      onPressed: () {},
                      child: const Text('Next row'),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    ));

    TvFocusZone.focus(scope);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(changes, [true]);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(changes, [true, false]);

    left.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(right.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(right.hasPrimaryFocus, isTrue);
    expect(lowerRight.hasPrimaryFocus, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
