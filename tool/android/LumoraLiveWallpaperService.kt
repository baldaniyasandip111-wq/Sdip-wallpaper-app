package com.lumora.lumorawalls

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.max

class LumoraLiveWallpaperService : WallpaperService() {
    override fun onCreateEngine(): Engine = LumoraEngine()

    inner class LumoraEngine : Engine(), SensorEventListener {
        private val handler = Handler(Looper.getMainLooper())
        private val sensorManager by lazy { getSystemService(SENSOR_SERVICE) as SensorManager }
        private val accelerometer by lazy { sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) }
        private var wallpaper: Bitmap? = null
        private var tiltX = 0f
        private var tiltY = 0f
        private var visible = false
        private var surfaceWidth = 1
        private var surfaceHeight = 1

        private val clockPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif-thin", Typeface.NORMAL)
            setShadowLayer(12f, 0f, 3f, 0x99000000.toInt())
        }
        private val datePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFF4EFFF.toInt()
            textAlign = Paint.Align.CENTER
            textSize = 25f
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            setShadowLayer(8f, 0f, 2f, 0x99000000.toInt())
        }
        private val overlayPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0x18030A20
        }

        private val drawRunner = object : Runnable {
            override fun run() {
                if (!visible) return
                drawFrame()
                handler.postDelayed(this, 1000L)
            }
        }

        override fun onCreate(surfaceHolder: SurfaceHolder) {
            super.onCreate(surfaceHolder)
            wallpaper = BitmapFactory.decodeFile(File(filesDir, "lumora_live_wallpaper.jpg").absolutePath)
            setTouchEventsEnabled(false)
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            surfaceWidth = width.coerceAtLeast(1)
            surfaceHeight = height.coerceAtLeast(1)
            drawFrame()
        }

        override fun onVisibilityChanged(isVisible: Boolean) {
            visible = isVisible
            handler.removeCallbacks(drawRunner)
            if (visible) {
                accelerometer?.let {
                    sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
                }
                handler.post(drawRunner)
            } else {
                sensorManager.unregisterListener(this)
            }
        }

        override fun onDestroy() {
            visible = false
            handler.removeCallbacks(drawRunner)
            sensorManager.unregisterListener(this)
            wallpaper?.recycle()
            wallpaper = null
            super.onDestroy()
        }

        override fun onSensorChanged(event: SensorEvent) {
            if (event.sensor.type != Sensor.TYPE_ACCELEROMETER) return
            // Gentle depth movement; clamp to keep the composition readable.
            tiltX = (event.values[0] / 9.8f).coerceIn(-1f, 1f) * 18f
            tiltY = (event.values[1] / 9.8f).coerceIn(-1f, 1f) * 22f
            if (visible) drawFrame()
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

        private fun drawFrame() {
            val holder: SurfaceHolder = surfaceHolder
            var canvas: Canvas? = null
            try {
                canvas = holder.lockCanvas()
                if (canvas != null) {
                    val w = canvas.width.toFloat()
                    val h = canvas.height.toFloat()
                    canvas.drawColor(Color.rgb(5, 8, 28))

                    val image = wallpaper
                    if (image != null && !image.isRecycled) {
                        val scale = max(w / image.width, h / image.height) * 1.10f
                        val drawW = image.width * scale
                        val drawH = image.height * scale
                        val cx = (w - drawW) / 2f + tiltX
                        val cy = (h - drawH) / 2f + tiltY
                        canvas.drawBitmap(
                            image,
                            null,
                            RectF(cx, cy, cx + drawW, cy + drawH),
                            Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                        )
                    }

                    canvas.drawRect(0f, 0f, w, h, overlayPaint)
                    val density = resources.displayMetrics.density
                    val time = SimpleDateFormat("h:mm", Locale.getDefault()).format(Date())
                    val date = SimpleDateFormat("EEEE, d MMMM", Locale.getDefault()).format(Date())
                    clockPaint.textSize = 88f * density
                    datePaint.textSize = 17f * density
                    val centerX = w / 2f
                    val clockY = h * .30f
                    canvas.drawText(date, centerX, clockY - 74f * density, datePaint)
                    canvas.drawText(time, centerX, clockY + 10f * density, clockPaint)
                }
            } catch (_: Exception) {
                // Wallpaper engines can lose their surface while the launcher transitions.
            } finally {
                if (canvas != null) {
                    try {
                        holder.unlockCanvasAndPost(canvas)
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }
}
