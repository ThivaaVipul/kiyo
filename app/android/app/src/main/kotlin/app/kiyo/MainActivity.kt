package app.kiyo

import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The in-app update (lib/core/update/apk_installer.dart): opens Android's installer on a downloaded APK.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kiyo/updates").setMethodCallHandler { call, result ->
            val path = call.argument<String>("path")
            if (call.method != "install" || path == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val apk = FileProvider.getUriForFile(this, "$packageName.updates", File(path))
                startActivity(
                    Intent(Intent.ACTION_VIEW)
                        .setDataAndType(apk, "application/vnd.android.package-archive")
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success(null)
            } catch (e: Exception) {
                // No installer to open it, or a file outside cache/updates/.
                result.error("install", e.message, null)
            }
        }
    }
}

/** Hands the installer the files the manifest's meta-data names (res/xml/update_paths.xml). A subclass of its own,
 *  as the androidx docs advise. */
class UpdateFileProvider : FileProvider()
