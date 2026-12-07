package com.lumora.lumorawalls

import android.app.WallpaperManager
import android.graphics.BitmapFactory
import android.os.Build
import android.view.Gravity
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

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

        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            "lumoraNative",
            object : GoogleMobileAdsPlugin.NativeAdFactory {
                override fun createNativeAd(
                    nativeAd: NativeAd,
                    customOptions: MutableMap<String, Any>?
                ): NativeAdView {
                    val adView = NativeAdView(this@MainActivity)
                    val layout = LinearLayout(this@MainActivity).apply {
                        orientation = LinearLayout.VERTICAL
                        setPadding(18, 14, 18, 14)
                    }
                    val headline = TextView(this@MainActivity).apply {
                        text = nativeAd.headline ?: "Sponsored"
                        textSize = 14f
                        setTextColor(android.graphics.Color.WHITE)
                        setTypeface(null, android.graphics.Typeface.BOLD)
                    }
                    val body = TextView(this@MainActivity).apply {
                        text = nativeAd.body ?: ""
                        textSize = 12f
                        setTextColor(0xFFB9BED1.toInt())
                        setPadding(0, 5, 0, 7)
                    }
                    val action = TextView(this@MainActivity).apply {
                        text = nativeAd.callToAction ?: "Learn more"
                        textSize = 11f
                        gravity = Gravity.CENTER
                        setTextColor(android.graphics.Color.WHITE)
                        setPadding(18, 10, 18, 10)
                        setBackgroundColor(0xFF6752A5.toInt())
                    }
                    layout.addView(headline)
                    layout.addView(body)
                    layout.addView(
                        action,
                        LinearLayout.LayoutParams(
                            ViewGroup.LayoutParams.WRAP_CONTENT,
                            ViewGroup.LayoutParams.WRAP_CONTENT
                        )
                    )
                    adView.addView(layout)
                    adView.headlineView = headline
                    adView.bodyView = body
                    adView.callToActionView = action
                    adView.setNativeAd(nativeAd)
                    return adView
                }
            }
        )
    }
}
