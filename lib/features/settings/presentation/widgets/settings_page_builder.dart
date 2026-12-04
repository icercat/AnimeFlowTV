import 'package:anime_flow/shared/widgets/top_gradient_mask.dart';
import 'package:anime_flow/core/utils/android_tv.dart';
import 'package:anime_flow/shared/widgets/tv_controls.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPageBuilder extends StatelessWidget {
  const SettingsPageBuilder({super.key, required this.builder});

  final WidgetBuilder builder;

  static bool get extendBodyBehindAppBar => !AndroidTv.active;

  static double topInsetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SettingsTopInset>()?.height ??
      0;

  @override
  Widget build(BuildContext context) => _SettingsTopInset(
        height: AndroidTv.active
            ? 0
            : MediaQuery.paddingOf(context).top + kToolbarHeight,
        child: Builder(builder: builder),
      );
}

Future<T?> showSettingsDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  if (AndroidTv.active) {
    return showRemoteDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
    );
  }
  return showDialog<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
  );
}

class SettingsSlider extends StatelessWidget {
  const SettingsSlider({super.key, required this.child});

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

class SettingsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SettingsAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.maskColor,
  });

  final Widget title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool automaticallyImplyLeading;
  final Color? maskColor;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        title: title,
        leading: leading,
        actions: actions,
        automaticallyImplyLeading: automaticallyImplyLeading,
        toolbarHeight: preferredSize.height,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        forceMaterialTransparency: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: IgnorePointer(
          child: SizedBox.expand(
            child: TopGradientMask(color: maskColor),
          ),
        ),
      );
}

class _SettingsTopInset extends InheritedWidget {
  const _SettingsTopInset({required this.height, required super.child});
  final double height;

  @override
  bool updateShouldNotify(_SettingsTopInset oldWidget) =>
      height != oldWidget.height;
}
