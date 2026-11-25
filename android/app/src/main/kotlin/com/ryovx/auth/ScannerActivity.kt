package com.ryovx.auth

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeReader
import java.util.concurrent.Executors

class ScannerActivity : ComponentActivity() {
    private val exec = Executors.newSingleThreadExecutor()
    private val reader = QRCodeReader()
    private val hints = mapOf(
        DecodeHintType.TRY_HARDER to true,
        DecodeHintType.POSSIBLE_FORMATS to listOf(BarcodeFormat.QR_CODE)
    )
    @Volatile private var done = false
    private lateinit var preview: PreviewView

    private val ask = registerForActivityResult(ActivityResultContracts.RequestPermission()) { ok ->
        if (ok) start() else finishWith(null, "permission")
    }

    private class Frame(c: Context) : View(c) {
        private val dim = Paint().apply { color = Color.argb(120, 0, 0, 0) }
        private val line = Paint().apply {
            color = Color.parseColor("#19E1E1"); style = Paint.Style.STROKE; strokeWidth = 6f; isAntiAlias = true
        }
        override fun onDraw(canvas: Canvas) {
            val s = minOf(width, height) * 0.7f
            val r = RectF((width - s) / 2, (height - s) / 2 - height * 0.05f, (width + s) / 2, (height + s) / 2 - height * 0.05f)
            canvas.drawRect(0f, 0f, width.toFloat(), r.top, dim)
            canvas.drawRect(0f, r.bottom, width.toFloat(), height.toFloat(), dim)
            canvas.drawRect(0f, r.top, r.left, r.bottom, dim)
            canvas.drawRect(r.right, r.top, width.toFloat(), r.bottom, dim)
            canvas.drawRoundRect(r, 28f, 28f, line)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        val root = FrameLayout(this).apply { setBackgroundColor(Color.BLACK); fitsSystemWindows = true }
        preview = PreviewView(this).apply { implementationMode = PreviewView.ImplementationMode.COMPATIBLE }
        root.addView(preview, FrameLayout.LayoutParams(-1, -1))
        root.addView(Frame(this), FrameLayout.LayoutParams(-1, -1))
        val d = resources.displayMetrics.density
        root.addView(TextView(this).apply {
            text = intent.getStringExtra("hint") ?: ""
            setTextColor(Color.WHITE); textSize = 16f; gravity = Gravity.CENTER
            setPadding((24 * d).toInt(), 0, (24 * d).toInt(), 0)
        }, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM).apply { bottomMargin = (120 * d).toInt() })
        root.addView(TextView(this).apply {
            text = intent.getStringExtra("close") ?: ""
            setTextColor(Color.WHITE); textSize = 17f; gravity = Gravity.CENTER
            setBackgroundColor(Color.argb(150, 20, 24, 28))
            setPadding((28 * d).toInt(), (14 * d).toInt(), (28 * d).toInt(), (14 * d).toInt())
            isClickable = true
            setOnClickListener { finishWith(null, "cancel") }
        }, FrameLayout.LayoutParams(-2, -2, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL).apply { bottomMargin = (36 * d).toInt() })
        setContentView(root)
        if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) start()
        else ask.launch(Manifest.permission.CAMERA)
    }

    private fun start() {
        val f = ProcessCameraProvider.getInstance(this)
        f.addListener({
            try {
                val p = f.get()
                val pv = Preview.Builder().build().also { it.setSurfaceProvider(preview.surfaceProvider) }
                val an = ImageAnalysis.Builder().setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                an.setAnalyzer(exec) { analyze(it) }
                p.unbindAll()
                p.bindToLifecycle(this, CameraSelector.DEFAULT_BACK_CAMERA, pv, an)
            } catch (e: Exception) {
                finishWith(null, "camera")
            }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun analyze(img: ImageProxy) {
        try {
            if (done) return
            val pl = img.planes[0]
            val buf = pl.buffer
            val data = ByteArray(buf.remaining())
            buf.get(data)
            val src = PlanarYUVLuminanceSource(data, pl.rowStride, img.height, 0, 0, img.width, img.height, false)
            val t = try {
                reader.decode(BinaryBitmap(HybridBinarizer(src)), hints).text
            } catch (e: Exception) {
                null
            } finally {
                reader.reset()
            }
            data.fill(0)
            if (t != null && t.isNotEmpty()) runOnUiThread { finishWith(t, null) }
        } finally {
            img.close()
        }
    }

    private fun finishWith(text: String?, err: String?) {
        if (done && text == null) return
        done = true
        setResult(if (text != null) RESULT_OK else RESULT_CANCELED, Intent().putExtra("text", text).putExtra("err", err))
        finish()
    }

    override fun onDestroy() {
        super.onDestroy()
        exec.shutdown()
    }
}
