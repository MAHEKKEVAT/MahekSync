package com.mahek.maheksync

import io.flutter.embedding.android.FlutterActivity

import android.graphics.BitmapFactory
import android.graphics.pdf.PdfRenderer
import android.os.Build
import android.os.ParcelFileDescriptor
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val executor = Executors.newSingleThreadExecutor()
    @Volatile private var cancelled = -1
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "maheksync/pan_reader")
            .setMethodCallHandler { call, result ->
                if (call.method == "cancel") {
                    cancelled = call.arguments as Int
                    result.success(null)
                    return@setMethodCallHandler
                }
                val data = call.argument<ByteArray>("bytes")
                val id = call.argument<Int>("id")
                if (data == null || id == null) {
                    result.error("invalid", "Invalid input", null)
                    return@setMethodCallHandler
                }
                executor.execute {
                    try {
                        if (cancelled == id) error("Cancelled")
                        if (call.method == "pdf") {
                            val pages = pdfText(data,id)
                            runOnUiThread { result.success(pages) }
                        } else {
                            val bitmap = BitmapFactory.decodeByteArray(data, 0, data.size) ?: error("Decode")
                            val recognizer = if (call.argument<String>("language")?.contains("hin") == true)
                                TextRecognition.getClient(DevanagariTextRecognizerOptions.Builder().build())
                            else TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                            try {
                                val blocks = com.google.android.gms.tasks.Tasks.await(
                                    recognizer.process(InputImage.fromBitmap(bitmap, 0))
                                ).textBlocks
                                val text = blocks.flatMap { it.lines }.joinToString("\n") {
                                    if(it.confidence > 0 && it.confidence < 0.65f) "�" else it.text
                                }
                                runOnUiThread { result.success(if (cancelled==id) "" else text) }
                            } finally {
                                recognizer.close()
                                bitmap.recycle()
                            }
                        }
                    } catch (_: Exception) {
                        runOnUiThread { result.error("invalid","Cannot read document",null) }
                    } finally { data.fill(0) }
                }
            }
    }

    private fun pdfText(data: ByteArray, id: Int): List<String> {
        val file = File.createTempFile("pan", ".pdf", cacheDir)
        try {
            file.writeBytes(data)
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                PdfRenderer(fd).use { pdf ->
                    require(pdf.pageCount in 1..12)
                    return List(pdf.pageCount) { index ->
                        if (cancelled == id) error("Cancelled")
                        pdf.openPage(index).use { page ->
                            require(page.width.toLong()*page.height <= 4000000)
                            if (Build.VERSION.SDK_INT >= 35)
                                page.textContents.joinToString("\n") { it.text }
                            else ""
                        }
                    }
                }
            }
        } finally { file.delete() }
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
