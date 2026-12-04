import 'package:anime_flow/shared/widgets/tv_navigation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('D-pad enters the content and returns to the sidebar',
      (tester) async {
    final sidebar = FocusScopeNode();
    final content = FocusScopeNode();
    final settings = FocusNode();
    final search = FocusNode();
    addTearDown(sidebar.dispose);
    addTearDown(content.dispose);
    addTearDown(settings.dispose);
    addTearDown(search.dispose);
    var searchOpened = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            TvFocusZone(
              node: sidebar,
              directExits: const {TraversalDirection.right},
              exits: {TraversalDirection.right: search.requestFocus},
              child: Column(
                children: [
                  TvNavigationButton(label: 'Home', onPressed: () {}),
                  TvNavigationButton(
                    label: 'Settings',
                    focusNode: settings,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            Expanded(
              child: TvFocusZone(
                node: content,
                exits: {
                  TraversalDirection.left: () => TvFocusZone.focus(sidebar)
                },
                child: Column(
                  children: [
                    TvNavigationButton(
                      label: 'Search',
                      focusNode: search,
                      onPressed: () => searchOpened = true,
                    ),
                    TvNavigationButton(label: 'Downloads', onPressed: () {}),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));

    settings.requestFocus();
    await tester.pump();
    expect(settings.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(search.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(searchOpened, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(settings.hasPrimaryFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
