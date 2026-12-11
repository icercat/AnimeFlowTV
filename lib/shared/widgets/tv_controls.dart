import 'package:anime_flow/core/utils/android_tv.dart';
import 'package:anime_flow/shared/widgets/tv_navigation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TvSwitchTile extends StatelessWidget {
  const TvSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.leading,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onChanged != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: MergeSemantics(
        child: Semantics(
          toggled: value,
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: ButtonStyle(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                )),
                side: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.focused)
                        ? BorderSide(color: colors.primary, width: 3)
                        : BorderSide.none),
                backgroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.focused)
                        ? colors.primaryContainer
                        : colors.surfaceContainerLow),
                foregroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.disabled)
                        ? colors.onSurface.withValues(alpha: .38)
                        : colors.onSurface),
              ),
              onPressed: enabled ? () => onChanged!(!value) : null,
              child: Row(
                spacing: 12,
                children: [
                  if (leading != null) leading!,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        title,
                        if (subtitle != null)
                          DefaultTextStyle.merge(
                            style: Theme.of(context).textTheme.bodySmall,
                            child: subtitle!,
                          ),
                      ],
                    ),
                  ),
                  ExcludeFocus(
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: Switch(
                          value: value,
                          onChanged: enabled ? (_) {} : null,
                        ),
                      ),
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

/// Uses a dedicated D-pad focus scope for dialogs on Android TV.
Future<T?> showTvAwareDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool? useTvFocus,
}) {
  final tv = useTvFocus ?? AndroidTv.active;
  return showDialog<T>(
    context: context,
    requestFocus: tv ? true : null,
    barrierDismissible: barrierDismissible,
    builder: tv ? _tvPopupBuilder(context, builder) : builder,
  );
}

Future<T?> showTvAwareBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool? showDragHandle,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  final tv = AndroidTv.active;
  return showModalBottomSheet<T>(
    context: context,
    requestFocus: tv ? true : null,
    isScrollControlled: isScrollControlled,
    showDragHandle: showDragHandle,
    backgroundColor: backgroundColor,
    shape: shape,
    builder: tv ? _tvPopupBuilder(context, builder) : builder,
  );
}

WidgetBuilder _tvPopupBuilder(BuildContext origin, WidgetBuilder builder) {
  ProviderContainer? container;
  try {
    container = ProviderScope.containerOf(origin, listen: false);
  } on StateError {
    // A popup can also be used outside a Riverpod app.
  }
  final parent = container;
  return (_) {
    final popup = TvPopupFocus(child: Builder(builder: builder));
    return parent == null
        ? popup
        : PopupProviderScope(parent: parent, child: popup);
  };
}

/// Inherits route-scoped overrides with a separate Riverpod scheduler.
class PopupProviderScope extends StatefulWidget {
  const PopupProviderScope({
    super.key,
    required this.parent,
    required this.child,
  });

  final ProviderContainer parent;
  final Widget child;

  @override
  State<PopupProviderScope> createState() => _PopupProviderScopeState();
}

class _PopupProviderScopeState extends State<PopupProviderScope> {
  late final _container = ProviderContainer(parent: widget.parent);

  @override
  Widget build(BuildContext context) => UncontrolledProviderScope(
        container: _container,
        child: widget.child,
      );

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }
}

class TvPopupFocus extends StatefulWidget {
  const TvPopupFocus({super.key, required this.child});

  final Widget child;

  @override
  State<TvPopupFocus> createState() => _TvPopupFocusState();
}

class _TvPopupFocusState extends State<TvPopupFocus> {
  final _scope = FocusScopeNode(
    debugLabel: 'TV popup',
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  );
  bool _focusScheduled = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChanged);
    _scheduleFocus();
  }

  void _onFocusChanged() {
    if (_scope.hasFocus &&
        FocusManager.instance.primaryFocus is FocusScopeNode) {
      _scheduleFocus();
    }
  }

  void _scheduleFocus() {
    if (_focusScheduled) return;
    _focusScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusScheduled = false;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (_scope.hasFocus &&
          FocusManager.instance.primaryFocus is! FocusScopeNode) {
        return;
      }
      TvFocusZone.focus(_scope);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final menuFocusStyle = ButtonStyle(
      side: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.focused)
              ? BorderSide(color: theme.colorScheme.tertiary, width: 3)
              : null),
    );
    return FocusScope.withExternalFocusNode(
      focusScopeNode: _scope,
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _onFocusChanged();
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: Theme(
            data: theme.copyWith(
              menuButtonTheme: MenuButtonThemeData(
                style: (theme.menuButtonTheme.style ?? const ButtonStyle())
                    .merge(menuFocusStyle),
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class TvSlider extends StatelessWidget {
  const TvSlider({super.key, required this.child});

  final Slider child;

  @override
  Widget build(BuildContext context) => AndroidTv.active
      ? MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(navigationMode: NavigationMode.directional),
          child: child,
        )
      : child;
}

/// Gives a custom touch target the same activation and focus feedback as a button.
class TvTapTarget extends StatefulWidget {
  const TvTapTarget({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.useTvFocus,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? useTvFocus;
  final BorderRadius borderRadius;

  @override
  State<TvTapTarget> createState() => _TvTapTargetState();
}

class _TvTapTargetState extends State<TvTapTarget> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    if (!(widget.useTvFocus ?? AndroidTv.active)) {
      return GestureDetector(onTap: widget.onTap, child: widget.child);
    }
    return Semantics(
      label: widget.label,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: widget.borderRadius,
          canRequestFocus: widget.onTap != null,
          onTap: widget.onTap,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              border: _focused
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary, width: 3)
                  : null,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
