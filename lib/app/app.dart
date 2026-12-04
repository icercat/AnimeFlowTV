import 'dart:io';
import 'package:anime_flow/app/localization/app_localizations.dart';
import 'package:anime_flow/app/localization/app_localizations_delegates.dart';
import 'package:anime_flow/app/localization/locale_provider.dart';
import 'package:anime_flow/app/router/app_router.dart';
import 'package:anime_flow/app/theme/theme_provider.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anime_flow/shared/widgets/windows_title_bar.dart';
import 'package:anime_flow/app/app_version.dart';
import 'package:anime_flow/core/constants/assets_path_constants.dart';
import 'package:anime_flow/core/utils/android_tv.dart';
import 'package:anime_flow/features/user/presentation/widgets/collection_sync_lifecycle.dart';
import 'package:anime_flow/features/auth/presentation/widgets/oauth_notice_listener.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  ThemeData _themeForDevice(ThemeData theme) {
    if (!AndroidTv.active) return theme;
    return theme.copyWith(
      focusColor: theme.colorScheme.primary.withValues(alpha: 0.35),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          side: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.focused)
                  ? BorderSide(color: theme.colorScheme.primary, width: 3)
                  : BorderSide.none),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? child) {
        final themeState = ref.watch(themeProvider);
        final locale = ref.watch(localeProvider);
        final fontFamily = themeState.fontFamily;
        return MaterialApp.router(
          key: ValueKey(fontFamily),
          // debugShowCheckedModeBanner: false,
          routerConfig: appRouter,
          theme: _themeForDevice(
            buildLightTheme(themeState.seedColor, fontFamily: fontFamily),
          ),
          darkTheme: _themeForDevice(
            buildDarkTheme(themeState.seedColor, fontFamily: fontFamily),
          ),
          themeMode: themeState.themeMode,
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) {
            var body = BotToastInit()(context, child);
            if (!Platform.isAndroid) {
              body = AppVersionUpdateListener(child: body);
            }
            body = CollectionSyncLifecycle(child: body);
            body = OAuthNoticeListener(child: body);
            if (Platform.isWindows) {
              body = WindowsTitleBar(
                title: 'AnimeFlow',
                icon: SizedBox(
                    width: 25,
                    height: 25,
                    child: Image.asset(AssetsPathConstants.logo)),
                child: body,
              );
            }
            return body;
          },
        );
      },
    );
  }
}
