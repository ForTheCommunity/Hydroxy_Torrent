package io.gitlab.ForTheCommunity.hydroxy_rc

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "HydroxyRC"
        private const val INCOMING_LINKS_CHANNEL = "hydroxy/incoming_links"
    }

    private var incomingLinkChannel: MethodChannel? = null
    private var initialIncomingLink: Map<String, Any>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        initialIncomingLink = extractIncomingLink(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        incomingLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INCOMING_LINKS_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        val payload = initialIncomingLink
                        initialIncomingLink = null
                        result.success(payload)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractIncomingLink(intent) ?: return
        val channel = incomingLinkChannel
        if (channel != null) {
            channel.invokeMethod("onIncomingLink", payload)
        } else {
            initialIncomingLink = payload
        }
    }

    private fun extractIncomingLink(intent: Intent?): Map<String, Any>? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val uri = intent.data ?: return null

        if (uri.scheme.equals("magnet", ignoreCase = true)) {
            return mapOf(
                "type" to "magnet",
                "uri" to uri.toString(),
            )
        }

        return try {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes == null || bytes.isEmpty()) return null
            val fileName = resolveFileName(uri)
            mapOf(
                "type" to "torrent",
                "fileName" to fileName,
                "bytes" to bytes,
            )
        } catch (e: Exception) {
            Log.e(TAG, "Failed to read incoming torrent URI $uri: ${e.message}", e)
            null
        }
    }

    private fun resolveFileName(uri: Uri): String {
        if (uri.scheme == "content") {
            try {
                contentResolver.query(
                    uri,
                    arrayOf(OpenableColumns.DISPLAY_NAME),
                    null,
                    null,
                    null,
                )?.use { cursor ->
                    if (cursor.moveToFirst()) {
                        val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        if (idx >= 0) {
                            val name = cursor.getString(idx)
                            if (!name.isNullOrBlank()) return name
                        }
                    }
                }
            } catch (_: Exception) {
            }
        }
        return uri.lastPathSegment?.substringAfterLast('/')?.takeIf { it.isNotBlank() }
            ?: "added.torrent"
    }
}
