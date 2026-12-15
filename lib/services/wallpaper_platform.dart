import 'package:flutter/services.dart';

class WallpaperPlatform {
  static const MethodChannel _channel =
      MethodChannel('lumora.wallpaper/platform');

  static Future<void> apply({
    required Uint8List imageBytes,
    required String target,
  }) async {
    await _channel.invokeMethod<bool>('setWallpaper', {
      'bytes': imageBytes,
      'target': target,
    });
  }

  static Future<void> applyLive({required Uint8List imageBytes}) async {
    await _channel.invokeMethod<bool>('setLiveWallpaper', {
      'bytes': imageBytes,
    });
  }
}
