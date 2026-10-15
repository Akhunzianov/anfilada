package ru.spbu.anfilada

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import androidx.core.content.FileProvider
import java.io.File

class MainActivity : FlutterActivity() {
    private var photoResult: MethodChannel.Result? = null
    private var cameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val photoCache = File(cacheDir, "quest_photos").apply { mkdirs() }
        photoCache.listFiles()?.filter { it.name.startsWith("quest-") && it.extension == "jpg" }
            ?.forEach { it.delete() }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anfilada/photos")
            .setMethodCallHandler { call, result ->
                if (call.method != "camera" && call.method != "gallery") {
                    result.notImplemented()
                } else if (photoResult != null) {
                    result.error("busy", "Photo picker is already open", null)
                } else {
                    photoResult = result
                    try {
                        val intent = if (call.method == "camera") {
                            val file = File.createTempFile("quest-", ".jpg", photoCache)
                            cameraFile = file
                            val uri = FileProvider.getUriForFile(this, "$packageName.photos", file)
                            Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                                clipData = android.content.ClipData.newRawUri("photo", uri)
                                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                        } else {
                            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                type = "image/*"
                                addCategory(Intent.CATEGORY_OPENABLE)
                            }
                        }
                        startActivityForResult(intent, 701)
                    } catch (error: Exception) {
                        cameraFile?.delete()
                        cameraFile = null
                        photoResult = null
                        result.error("picker_failed", error.message, null)
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 701) return
        val result = photoResult ?: return
        photoResult = null
        val file = cameraFile
        cameraFile = null
        if (resultCode != Activity.RESULT_OK) {
            file?.delete()
            result.success(null)
            return
        }
        val uri = file?.let { Uri.fromFile(it) } ?: data?.data
        if (uri == null) { result.success(null); return }
        Thread {
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { stream ->
                    val buffer = java.io.ByteArrayOutputStream()
                    val chunk = ByteArray(8192)
                    var count = stream.read(chunk)
                    while (count != -1) {
                        if (buffer.size() + count > 20 * 1024 * 1024) {
                            throw IllegalArgumentException("Image too large")
                        }
                        buffer.write(chunk, 0, count)
                        count = stream.read(chunk)
                    }
                    buffer.toByteArray()
                }
                runOnUiThread { result.success(bytes) }
            } catch (error: Exception) {
                runOnUiThread { result.error("read_failed", error.message, null) }
            } finally {
                file?.delete()
            }
        }.start()
    }
}
