package rs.raf.rma.device_guide_export

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.util.concurrent.Executors

/** Own native implementation: PdfDocument and Storage Access Framework. */
class DeviceGuideExportPlugin : FlutterPlugin, MethodChannel.MethodCallHandler,
    ActivityAware, PluginRegistry.ActivityResultListener {

    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private var activityBinding: ActivityPluginBinding? = null
    private var pending: PendingExport? = null
    private var executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        if (executor.isShutdown) executor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "rs.raf.rma/device_guide_export")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "exportDeviceGuide") {
            result.notImplemented()
            return
        }
        if (pending != null) {
            result.error("busy", "A PDF export is already in progress.", null)
            return
        }
        val document = GuideDocument.from(call.arguments)
        if (document == null) {
            result.error("invalid_arguments", "A guide needs a title and valid text fields.", null)
            return
        }
        val activity = activityBinding?.activity
        if (activity == null) {
            result.success("unsupported")
            return
        }
        pending = PendingExport(document, result)
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/pdf"
            putExtra(Intent.EXTRA_TITLE, document.fileName)
        }
        try {
            // SAF gives access to this document only; no storage permission.
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, EXPORT_REQUEST)
        } catch (_: ActivityNotFoundException) {
            finish("unsupported")
        } catch (_: SecurityException) {
            finish("permission_denied")
        } catch (_: RuntimeException) {
            finish("failed")
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != EXPORT_REQUEST) return false
        val request = pending ?: return true
        if (resultCode != Activity.RESULT_OK) {
            finish("cancelled")
            return true
        }
        val uri = data?.data
        if (uri == null) {
            finish("failed")
            return true
        }
        request.writing = true
        executor.execute {
            val outcome = try {
                val stream = context.contentResolver.openOutputStream(uri, "wt")
                    ?: throw java.io.IOException("The document provider returned no stream.")
                stream.use { GuidePdfWriter.write(request.document, it) }
                "saved"
            } catch (_: SecurityException) {
                "permission_denied"
            } catch (_: Exception) {
                "failed"
            }
            main.post {
                // A detached engine or a finished request gets no late reply.
                if (pending === request) finish(outcome)
            }
        }
        return true
    }

    private fun finish(outcome: String) {
        val request = pending ?: return
        pending = null
        request.result.success(outcome)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        // Keep the request when Android recreates the Activity (e.g. rotation).
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        if (pending?.writing == false) finish("cancelled")
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        finish("cancelled")
        channel.setMethodCallHandler(null)
        executor.shutdown()
    }

    private class PendingExport(val document: GuideDocument, val result: MethodChannel.Result) {
        var writing = false
    }

    companion object {
        private const val EXPORT_REQUEST = 49317
    }
}
