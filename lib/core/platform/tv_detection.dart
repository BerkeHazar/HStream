import 'dart:io';

import 'package:flutter/services.dart';

/// Cihazın Android TV / Google TV olup olmadığını yerel kanaldan sorar.
///
/// Desteklenmeyen platformlarda ve kanal hatasında `false` döner.
Future<bool> detectTelevision() async {
  if (!Platform.isAndroid) return false;
  const channel = MethodChannel('hstream/device');
  try {
    return await channel.invokeMethod<bool>('isTv') ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
