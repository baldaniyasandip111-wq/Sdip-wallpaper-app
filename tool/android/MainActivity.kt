package com.lumora.lumorawalls

import android.app.WallpaperManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.RectF
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.max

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

            var source: Bitmap? = null
            var screenBitmap: Bitmap? = null
            try {
                val bytes = call.argument<ByteArray>("bytes")
                val target = call.argument<String>("target") ?: "home"
                if (bytes == null || bytes.isEmpty()) {
                    result.error("INVALID_IMAGE", "Wallpaper image data is empty.", null)
                    return@setMethodCallHandler
                }
                source = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                if (source == null) {
                    result.error("INVALID_IMAGE", "Could not decode wallpaper image.", null)
                    return@setMethodCallHandler
                }

                val manager = WallpaperManager.getInstance(applicationContext)
                val metrics = resources.displayMetrics
                val targetWidth = max(metrics.widthPixels, manager.desiredMinimumWidth).coerceAtLeast(1)
                val targetHeight = max(metrics.heightPixels, manager.desiredMinimumHeight).coerceAtLeast(1)

                // Crop/scale the downloaded photo to the phone's portrait wallpaper canvas.
                // This prevents a landscape source image from appearing as a short strip
                // at the top of the Android wallpaper preview.
                val scale = max(
                    targetWidth.toFloat() / source.width,
                    targetHeight.toFloat() / source.height
                )
                val drawWidth = source.width * scale
                val drawHeight = source.height * scale
                val left = (targetWidth - drawWidth) / 2f
                val top = (targetHeight - drawHeight) / 2f
                screenBitmap = Bitmap.createBitmap(
                    targetWidth,
                    targetHeight,
                    Bitmap.Config.ARGB_8888
                )
                val canvas = Canvas(screenBitmap!!)
                canvas.drawBitmap(
                    source,
                    null,
                    RectF(left, top, left + drawWidth, top + drawHeight),
                    android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG)
                )

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    val flags = when (target) {
                        "home" -> WallpaperManager.FLAG_SYSTEM
                        "lock" -> WallpaperManager.FLAG_LOCK
                        "both" -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                        else -> WallpaperManager.FLAG_SYSTEM
                    }
                    manager.setBitmap(screenBitmap, null, true, flags)
                } else {
                    if (target != "home") {
                        result.error(
                            "UNSUPPORTED_TARGET",
                            "Lock-screen targeting requires Android 7.0 or newer.",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    @Suppress("DEPRECATION")
                    manager.setBitmap(screenBitmap)
                }
                result.success(true)
            } catch (exception: Exception) {
                result.error("WALLPAPER_ERROR", exception.message, null)
            } finally {
                if (screenBitmap != null && !screenBitmap!!.isRecycled) screenBitmap!!.recycle()
                if (source != null && !source!!.isRecycled) source!!.recycle()
            }
        }
    }
}
