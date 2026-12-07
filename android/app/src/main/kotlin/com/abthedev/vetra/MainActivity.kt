package com.abthedev.vetra

import android.content.Context
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterFragmentActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SMS_METHOD_CHANNEL,
        ).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
            when (call.method) {
                "queryInboxBatch" -> {
                    val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                    val offset = call.argument<Int>("offset") ?: 0
                    val limit = call.argument<Int>("limit") ?: 500
                    Thread {
                        try {
                            val items = queryInboxBatch(startMs, offset, limit)
                            mainHandler.post { result.success(items) }
                        } catch (e: SecurityException) {
                            mainHandler.post {
                                result.error("PERMISSION_DENIED", e.message, null)
                            }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("SMS_QUERY_ERROR", e.message, null)
                            }
                        }
                    }.start()
                }
                "countInbox" -> {
                    val startMs = (call.argument<Number>("startMs"))?.toLong() ?: 0L
                    Thread {
                        try {
                            val count = countInbox(startMs)
                            mainHandler.post { result.success(count) }
                        } catch (e: Exception) {
                            mainHandler.post { result.success(0) }
                        }
                    }.start()
                }
                "drainPendingSms" -> {
                    result.success(drainPendingSms())
                }
                "setPrivacyScreenEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    mainHandler.post {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            setRecentsScreenshotEnabled(!enabled)
                        } else if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SMS_EVENT_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                SmsEventDispatcher.onSmsReceived = { payload ->
                    mainHandler.post { eventSink?.success(payload) }
                }
            }

            override fun onCancel(arguments: Any?) {
                SmsEventDispatcher.onSmsReceived = null
                eventSink = null
            }
        })
    }

    private fun countInbox(startMs: Long): Int {
        val uri = Uri.parse("content://sms/inbox")
        val selection = if (startMs > 0L) "date >= ?" else null
        val selectionArgs = if (startMs > 0L) arrayOf(startMs.toString()) else null
        contentResolver.query(uri, arrayOf("_id"), selection, selectionArgs, null)?.use { cursor ->
            return cursor.count
        }
        return 0
    }

    private fun queryInboxBatch(
        startMs: Long,
        offset: Int,
        limit: Int,
    ): List<Map<String, Any?>> {
        val results = ArrayList<Map<String, Any?>>()
        val uri = Uri.parse("content://sms/inbox")
        val selection = if (startMs > 0L) "date >= ?" else null
        val selectionArgs = if (startMs > 0L) arrayOf(startMs.toString()) else null
        val sortOrder = "date DESC LIMIT $limit OFFSET $offset"

        contentResolver.query(uri, null, selection, selectionArgs, sortOrder)?.use { cursor ->
            val addressIdx = cursor.getColumnIndex("address")
            val bodyIdx = cursor.getColumnIndex("body")
            val dateIdx = cursor.getColumnIndex("date")
            val subIdx = cursor.getColumnIndex("sub_id")

            while (cursor.moveToNext()) {
                val sender = if (addressIdx >= 0) cursor.getString(addressIdx) ?: "" else ""
                val body = if (bodyIdx >= 0) cursor.getString(bodyIdx) ?: "" else ""
                val ts = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                val simSlot = if (subIdx >= 0 && !cursor.isNull(subIdx)) {
                    cursor.getInt(subIdx)
                } else {
                    null
                }
                results.add(
                    mapOf(
                        "sender" to sender,
                        "body" to body,
                        "timestampMs" to ts,
                        "simSlot" to simSlot,
                    )
                )
            }
        }
        return results
    }

    private fun drainPendingSms(): List<Map<String, Any?>> {
        val prefs = getSharedPreferences(SmsBroadcastReceiver.PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(SmsBroadcastReceiver.KEY_PENDING_QUEUE, null) ?: return emptyList()
        prefs.edit().remove(SmsBroadcastReceiver.KEY_PENDING_QUEUE).apply()

        val list = ArrayList<Map<String, Any?>>()
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            return emptyList()
        }
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            list.add(
                mapOf(
                    "sender" to obj.optString("sender", ""),
                    "body" to obj.optString("body", ""),
                    "timestampMs" to obj.optLong("timestampMs", 0L),
                    "simSlot" to if (obj.has("simSlot")) obj.optInt("simSlot") else null,
                )
            )
        }
        return list
    }

    companion object {
        private const val SMS_METHOD_CHANNEL = "com.abthedev.tracker.upi/sms"
        private const val SMS_EVENT_CHANNEL = "com.abthedev.tracker.upi/sms_events"
    }
}
