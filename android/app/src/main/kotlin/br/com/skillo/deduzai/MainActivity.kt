package br.com.skillo.deduzai

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val pending = ArrayDeque<Map<String, Any>>()
    private var eventSink: EventChannel.EventSink? = null
    private var initialRead = false
    private val stagingExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getInitialSharedFile") {
                val initial = if (initialRead) null else pending.removeFirstOrNull()
                initialRead = true
                result.success(initial)
                emitPending()
            } else {
                result.notImplemented()
            }
        }
        EventChannel(messenger, "$CHANNEL/events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    eventSink = events
                    emitPending()
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            },
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) receiveShare(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receiveShare(intent)
    }

    override fun onDestroy() {
        stagingExecutor.shutdown()
        pending.forEach { payload -> (payload["path"] as? String)?.let { File(it).delete() } }
        pending.clear()
        super.onDestroy()
    }

    private fun receiveShare(incoming: Intent) {
        if (incoming.action != Intent.ACTION_SEND &&
            incoming.action != Intent.ACTION_SEND_MULTIPLE
        ) return
        // A recreated activity must not stage the same launch intent again.
        setIntent(Intent(Intent.ACTION_MAIN).setClass(this, MainActivity::class.java))

        stagingExecutor.execute {
            val payload = try {
                stageFirstSupported(incoming)
            } catch (_: PdfTooLargeException) {
                mapOf("error" to "tooLarge")
            } catch (_: Exception) {
                mapOf("error" to "unreadable")
            }
            runOnUiThread {
                if (isDestroyed) {
                    (payload["path"] as? String)?.let { File(it).delete() }
                } else {
                    pending.addLast(payload)
                    emitPending()
                }
            }
        }
    }

    private fun emitPending() {
        val sink = eventSink ?: return
        if (!initialRead) return
        while (pending.isNotEmpty()) sink.success(pending.removeFirst())
    }

    @Suppress("DEPRECATION")
    private fun stageFirstSupported(incoming: Intent): Map<String, Any> {
        val streams = when (incoming.action) {
            Intent.ACTION_SEND_MULTIPLE ->
                incoming.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty()
            else -> listOfNotNull(incoming.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))
        }
        val uris = streams.ifEmpty {
            val clip = incoming.clipData
            List(clip?.itemCount ?: 0) { clip?.getItemAt(it)?.uri }.filterNotNull()
        }
        if (uris.isEmpty()) {
            val error = if (isSupported(incoming.type.orEmpty())) "unreadable" else "unsupported"
            return mapOf("error" to error)
        }
        for (uri in uris) {
            if (uri.scheme != "content") continue
            val resolved = contentResolver.getType(uri)?.lowercase()
            val mimeType = if (resolved.isNullOrBlank() || resolved == "application/octet-stream") {
                incoming.type?.lowercase().orEmpty()
            } else {
                resolved
            }
            if (!isSupported(mimeType)) continue
            val extension = MimeTypeMap.getSingleton().getExtensionFromMimeType(mimeType) ?: "tmp"
            val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
            val directory = File(cacheDir, "shared_intake").apply { mkdirs() }
            val destination = File(directory, "${UUID.randomUUID()}.$extension")
            try {
                val stream = contentResolver.openInputStream(uri)
                    ?: throw IOException("No stream for shared receipt")
                stream.use { input ->
                    destination.outputStream().use { output ->
                        if (mimeType != PDF_MIME) {
                            input.copyTo(output)
                        } else {
                            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
                            var size = 0L
                            var count = input.read(buffer)
                            while (count != -1) {
                                size += count
                                if (size > MAX_PDF_SIZE) throw PdfTooLargeException()
                                output.write(buffer, 0, count)
                                count = input.read(buffer)
                            }
                        }
                    }
                }
            } catch (error: Exception) {
                destination.delete()
                throw error
            }
            return mapOf(
                "path" to destination.path,
                "mimeType" to mimeType,
                "fileName" to (name ?: "comprovante.$extension"),
                "extraFileCount" to uris.size - 1,
            )
        }
        return mapOf("error" to "unsupported")
    }

    private fun isSupported(mimeType: String) = mimeType == PDF_MIME || mimeType.startsWith("image/")

    private class PdfTooLargeException : IOException()

    companion object {
        private const val CHANNEL = "br.com.skillo.deduzai/share_intake"
        private const val PDF_MIME = "application/pdf"
        private const val MAX_PDF_SIZE = 20L * 1024 * 1024
    }
}
