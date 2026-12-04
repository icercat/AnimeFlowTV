import 'package:anime_flow/app/localization/app_localizations.dart';
import 'package:anime_flow/shared/navigation/app_navigator_provider.dart';
import 'package:anime_flow/shared/navigation/settings_destination.dart';
import 'package:anime_flow/shared/widgets/tv_navigation.dart';
import 'package:material_ui/material_ui.dart';

import 'shell_navigation_tabs.dart';

class AndroidTvShell extends StatefulWidget {
  const AndroidTvShell({
    super.key,
    required this.child,
    required this.selectedIndex,
    required this.onSelected,
  });

  final Widget child;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<AndroidTvShell> createState() => _AndroidTvShellState();
}

class _AndroidTvShellState extends State<AndroidTvShell> {
  final _sidebar = FocusScopeNode(debugLabel: 'TV sidebar');
  final _content = FocusScopeNode(debugLabel: 'TV main content');
  final _sidebarSearch = FocusNode(debugLabel: 'TV sidebar search');
  final _contentEntry = FocusNode(debugLabel: 'TV main entry');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
        _sidebarSearch.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _sidebar.dispose();
    _content.dispose();
    _sidebarSearch.dispose();
    _contentEntry.dispose();
    super.dispose();
  }

  void _focusContent() {
    if (_contentEntry.context != null && _contentEntry.canRequestFocus) {
      _contentEntry.requestFocus();
    } else {
      TvFocusZone.focus(_content);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tabs = shellNavigationTabs(l10n);
    final navigator = appNavigatorOf(context);
    return Scaffold(
      body: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            TvFocusZone(
              node: _sidebar,
              directExits: const {TraversalDirection.right},
              exits: {TraversalDirection.right: _focusContent},
              child: SizedBox(
                width: 118,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TvNavigationButton(
                      focusNode: _sidebarSearch,
                      label: l10n.search,
                      icon: Icons.search,
                      alignment: Alignment.centerLeft,
                      onPressed: () => navigator.openSearch<void>(),
                    ),
                    const SizedBox(height: 12),
                    for (final (index, tab) in tabs.indexed)
                      TvNavigationButton(
                        label: tab.title,
                        icon: tab.icon,
                        alignment: Alignment.centerLeft,
                        selected: widget.selectedIndex == index,
                        onPressed: () => widget.onSelected(index),
                      ),
                    const SizedBox(height: 12),
                    TvNavigationButton(
                      label: l10n.settings,
                      icon: Icons.settings_outlined,
                      alignment: Alignment.centerLeft,
                      selected: widget.selectedIndex == null,
                      onPressed: widget.selectedIndex == null
                          ? _focusContent
                          : () => navigator.openSettings<void>(
                                destination: SettingsDestination.menu,
                              ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ClipRect(
                child: TvFocusZone(
                  node: _content,
                  exits: {
                    TraversalDirection.left: () => TvFocusZone.focus(_sidebar),
                  },
                  child:
                      TvContentEntry(node: _contentEntry, child: widget.child),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
