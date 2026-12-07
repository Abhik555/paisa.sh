package com.abthedev.vetra

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import org.json.JSONArray
import org.json.JSONObject

/**
 * Receives incoming SMS broadcasts even when the Flutter UI is inactive.
 *
 * Forwards live messages to the active EventChannel listener if attached, and
 * persists a small bounded queue in SharedPreferences so messages received in
 * the background are synced cleanly on next launch or WorkManager run.
 */
class SmsBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (Telephony.Sms.Intents.SMS_RECEIVED_ACTION != intent.action) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (messages.isNullOrEmpty()) return

        val grouped = LinkedHashMap<String, StringBuilder>()
        var timestampMs = System.currentTimeMillis()
        for (sms in messages) {
            val sender = sms.displayOriginatingAddress ?: sms.originatingAddress ?: ""
            val body = sms.messageBody ?: ""
            timestampMs = sms.timestampMillis
            grouped.getOrPut(sender) { StringBuilder() }.append(body)
        }

        val simSlot = intent.extras?.let { extras ->
            when {
                extras.containsKey("subscription") -> extras.getInt("subscription", -1)
                extras.containsKey("android.telephony.extra.SUBSCRIPTION_INDEX") ->
                    extras.getInt("android.telephony.extra.SUBSCRIPTION_INDEX", -1)
                extras.containsKey("slot") -> extras.getInt("slot", -1)
                else -> -1
            }
        }?.takeIf { it >= 0 }

        for ((sender, bodyBuilder) in grouped) {
            val payload = mapOf(
                "sender" to sender,
                "body" to bodyBuilder.toString(),
                "timestampMs" to timestampMs,
                "simSlot" to simSlot,
            )

            // Deliver immediately if Flutter EventChannel is listening.
            val deliveredLive = SmsEventDispatcher.dispatch(payload)
            if (!deliveredLive) {
                enqueuePendingSms(context, payload)
            }
        }
    }

    private fun enqueuePendingSms(context: Context, payload: Map<String, Any?>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_PENDING_QUEUE, "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        val obj = JSONObject().apply {
            put("sender", payload["sender"] as String)
            put("body", payload["body"] as String)
            put("timestampMs", payload["timestampMs"] as Long)
            if (payload["simSlot"] != null) {
                put("simSlot", payload["simSlot"] as Int)
            }
        }
        arr.put(obj)
        // Keep queue bounded to latest 200 items to prevent unbounded growth.
        val trimmed = JSONArray()
        val start = maxOf(0, arr.length() - 200)
        for (i in start until arr.length()) {
            trimmed.put(arr.get(i))
        }
        prefs.edit().putString(KEY_PENDING_QUEUE, trimmed.toString()).apply()
    }

    companion object {
        const val PREFS_NAME = "rupee_glass_sms_queue"
        const val KEY_PENDING_QUEUE = "pending_sms_json"
    }
}

object SmsEventDispatcher {
    @Volatile
    var onSmsReceived: ((Map<String, Any?>) -> Unit)? = null

    fun dispatch(payload: Map<String, Any?>): Boolean {
        val listener = onSmsReceived ?: return false
        listener(payload)
        return true
    }
}
