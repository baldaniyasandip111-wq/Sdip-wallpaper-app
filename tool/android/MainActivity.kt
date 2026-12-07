package com.lumora.lumorawalls

import android.app.WallpaperManager
import android.graphics.BitmapFactory
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "lumora.wallpaper/platform"
        ).setMethodCallHandler { call, result ->
            if (call.method != "setWallpaper") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            try {
                val bytes = call.argument<ByteArray>("bytes")
                val target = call.argument<String>("target") ?: "home"
                if (bytes == null || bytes.isEmpty()) {
                    result.error("INVALID_IMAGE", "Wallpaper image data is empty.", null)
                    return@setMethodCallHandler
                }
                val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                if (bitmap == null) {
                    result.error("INVALID_IMAGE", "Could not decode wallpaper image.", null)
                    return@setMethodCallHandler
                }

                val manager = WallpaperManager.getInstance(applicationContext)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val flags = when (target) {
                        "home" -> WallpaperManager.FLAG_SYSTEM
                        "lock" -> WallpaperManager.FLAG_LOCK
                        "both" -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                        else -> WallpaperManager.FLAG_SYSTEM
                    }
                    manager.setBitmap(bitmap, null, true, flags)
                } else {
                    if (target != "home") {
                        bitmap.recycle()
                        result.error(
                            "UNSUPPORTED_TARGET",
                            "Lock-screen targeting requires Android 7.0 or newer.",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    @Suppress("DEPRECATION")
                    manager.setBitmap(bitmap)
                }
                bitmap.recycle()
                result.success(true)
            } catch (exception: Exception) {
                result.error("WALLPAPER_ERROR", exception.message, null)
            }
        }
    }
}
