import 'package:anime_flow/core/utils/android_tv.dart';
import 'package:anime_flow/shared/widgets/tv_navigation.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a modal with a focusable first action and an isolated D-pad scope.
Future<T?> showRemoteDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) =>
    showDialog<T>(
      context: context,
      requestFocus: true,
      barrierDismissible: barrierDismissible,
      builder: (context) => _RemoteDialogFocus(child: builder(context)),
    );

class _RemoteDialogFocus extends StatefulWidget {
  const _RemoteDialogFocus({required this.child});

  final Widget child;

  @override
  State<_RemoteDialogFocus> createState() => _RemoteDialogFocusState();
}

class _RemoteDialogFocusState extends State<_RemoteDialogFocus> {
  final _scope = FocusScopeNode(debugLabel: 'TV dialog');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scope.focusedChild == null) TvFocusZone.focus(_scope);
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusScope.withExternalFocusNode(
      focusScopeNode: _scope, child: widget.child);
}

/// Gives a custom touch target the same activation and focus feedback as a button.
class TvTapTarget extends StatefulWidget {
  const TvTapTarget({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final BorderRadius borderRadius;

  @override
  State<TvTapTarget> createState() => _TvTapTargetState();
}

class _TvTapTargetState extends State<TvTapTarget> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    if (!AndroidTv.active) {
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
