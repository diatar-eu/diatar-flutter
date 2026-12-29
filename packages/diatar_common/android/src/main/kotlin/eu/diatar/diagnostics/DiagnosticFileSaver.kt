package eu.diatar.diagnostics

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

class DiagnosticFileSaver(private val activity: Activity) {
    private companion object {
        const val REQUEST_SAVE = 6094
    }

    private var pending: Pair<ByteArray, MethodChannel.Result>? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "diatar/diagnostics").setMethodCallHandler { call, result ->
            if (call.method != "save") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val name = call.argument<String>("name")
            val bytes = call.argument<ByteArray>("bytes")
            if (name == null || bytes == null || pending != null) {
                result.error("diagnostic_save_failed", null, null)
                return@setMethodCallHandler
            }
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "text/plain"
                putExtra(Intent.EXTRA_TITLE, name)
            }
            pending = bytes to result
            try {
                activity.startActivityForResult(intent, REQUEST_SAVE)
            } catch (_: Exception) {
                pending = null
                result.error("diagnostic_picker_failed", null, null)
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_SAVE) return false
        val (bytes, result) = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return true
        }
        Thread {
            try {
                val stream = activity.contentResolver.openOutputStream(uri)
                    ?: throw IOException()
                stream.use { it.write(bytes) }
                result.success(true)
            } catch (_: Exception) {
                result.error("diagnostic_save_failed", null, null)
            }
        }.start()
        return true
    }
}
