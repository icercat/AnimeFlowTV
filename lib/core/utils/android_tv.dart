import 'dart:io';

import 'package:flutter/services.dart';

class AndroidTv {
  AndroidTv._();

  static bool _active = false;
  static bool get active => _active;

  static Future<void> initialize() async {
    if (!Platform.isAndroid) return;
    const channel = MethodChannel('anime_flow/tv');
    try {
      _active = await channel.invokeMethod<bool>('isAndroidTv') ?? false;
    } on MissingPluginException {
      _active = false;
    } on PlatformException {
      _active = false;
    }
  }
}
