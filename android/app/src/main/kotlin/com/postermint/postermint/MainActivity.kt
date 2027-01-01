package com.postermint.postermint

import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOADS_CHANNEL = "com.postermint.app/downloads"
        private const val MAX_EXPORT_BYTES = 40 * 1024 * 1024 // 40 MB safety cap
        private val ALLOWED_MIME_TYPES = mapOf(
            "image/png" to "png",
            "application/pdf" to "pdf"
        )
        private val ILLEGAL_CHARS = Regex("[<>:\"/\\\\|?*\\u0000-\\u001F\\u007F]")
        private val MULTI_SPACE = Regex("\\s+")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOADS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "saveToDownloads") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("bytes")
                val rawName = call.argument<String>("fileName") ?: ""
                val mimeType = call.argument<String>("mimeType") ?: ""
                val expectedExt = ALLOWED_MIME_TYPES[mimeType]
                if (bytes == null || bytes.isEmpty() || bytes.size > MAX_EXPORT_BYTES || expectedExt == null) {
                    result.error("INVALID_EXPORT", "Invalid export payload", null)
                    return@setMethodCallHandler
                }
                val safeName = sanitizeBasename(rawName, expectedExt)
                try {
                    val savedLabel = writeToDownloads(bytes, safeName, mimeType)
                    if (savedLabel != null) {
                        result.success(savedLabel)
                    } else {
                        result.error("PERMISSION_DENIED", "Storage permission required on this Android version", null)
                    }
                } catch (e: Exception) {
                    result.error("SAVE_FAILED", "Could not write to Downloads", null)
                }
            }
    }

    private fun sanitizeBasename(rawName: String, expectedExt: String): String {
        val baseOnly = rawName.substringAfterLast('/').substringAfterLast('\\')
            .replace("..", "")
        val withoutExt = if (baseOnly.lowercase().endsWith(".$expectedExt")) {
            baseOnly.dropLast(expectedExt.length + 1)
        } else {
            baseOnly
        }
        var cleaned = ILLEGAL_CHARS.replace(withoutExt, " ")
            .replace(MULTI_SPACE, " ")
            .trim(' ', '.')
        if (cleaned.isEmpty()) {
            cleaned = "Design GO Poster"
        }
        if (cleaned.length > 96) {
            cleaned = cleaned.take(96).trim(' ', '.')
        }
        return "$cleaned.$expectedExt"
    }

    private fun writeToDownloads(bytes: ByteArray, fileName: String, mimeType: String): String? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore insert returned null")
            try {
                resolver.openOutputStream(uri)?.use { out ->
                    out.write(bytes)
                    out.flush()
                } ?: throw IllegalStateException("Could not open MediaStore stream")
                val doneValues = ContentValues().apply {
                    put(MediaStore.Downloads.IS_PENDING, 0)
                }
                resolver.update(uri, doneValues, null, null)
                return "Downloads/$fileName"
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        }

        // Legacy Android 7–9 (API 24–28): only proceed if legacy permission is granted.
        val granted = ContextCompat.checkSelfPermission(
            this,
            android.Manifest.permission.WRITE_EXTERNAL_STORAGE
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            return null
        }
        val downloadsDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        if (!downloadsDir.exists()) {
            downloadsDir.mkdirs()
        }
        val targetFile = uniqueFile(downloadsDir, fileName)
        FileOutputStream(targetFile).use { out ->
            out.write(bytes)
            out.flush()
        }
        MediaScannerConnection.scanFile(
            applicationContext,
            arrayOf(targetFile.absolutePath),
            arrayOf(mimeType),
            null
        )
        return "Downloads/${targetFile.name}"
    }

    private fun uniqueFile(dir: File, fileName: String): File {
        var candidate = File(dir, fileName)
        if (!candidate.exists()) return candidate
        val dot = fileName.lastIndexOf('.')
        val stem = if (dot > 0) fileName.substring(0, dot) else fileName
        val ext = if (dot > 0) fileName.substring(dot) else ""
        var i = 1
        while (candidate.exists() && i < 1000) {
            candidate = File(dir, "$stem ($i)$ext")
            i++
        }
        return candidate
    }
}
