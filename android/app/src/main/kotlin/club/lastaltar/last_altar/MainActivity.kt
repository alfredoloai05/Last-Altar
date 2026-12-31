package club.lastaltar.last_altar

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val saveCode = 7248
    private var pending: Pair<ByteArray, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "club.lastaltar/keepsakes")
            .setMethodCallHandler { call, result ->
                if (call.method != "savePng") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null || pending != null) {
                    result.error("busy", "No se pudo preparar la imagen.", null)
                    return@setMethodCallHandler
                }
                val kind = if (call.argument<Boolean>("portrait") == true) "Cronica" else "Ciudad"
                val create = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "image/png"
                    putExtra(Intent.EXTRA_TITLE, "LastAltar-$kind.png")
                }
                try {
                    pending = Pair(bytes, result)
                    startActivityForResult(create, saveCode)
                } catch (e: Exception) {
                    pending = null
                    result.error("picker", "Selector de archivos no disponible.", null)
                }
            }
    }

    @Deprecated("Uses the system document picker supplied by Activity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveCode) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (bytes, result) = pending ?: return
        pending = null
        val target = data?.data
        if (resultCode != Activity.RESULT_OK || target == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                checkNotNull(contentResolver.openOutputStream(target)).use { it.write(bytes) }
                runOnUiThread { result.success(true) }
            } catch (e: Exception) {
                runOnUiThread { result.error("write", "Error al escribir el archivo.", null) }
            }
        }.start()
    }
}
