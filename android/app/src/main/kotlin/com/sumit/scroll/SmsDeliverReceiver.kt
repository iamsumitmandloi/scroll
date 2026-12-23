package com.sumit.scroll

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.telephony.SubscriptionManager

/**
 * Default SMS App BroadcastReceiver for `android.provider.Telephony.SMS_DELIVER`.
 *
 * Writes incoming SMS to `content://sms/inbox` immediately, extracts OTP if
 * present, posts a grouped notification (with inline reply + 1-tap Copy OTP),
 * and forwards the payload to Flutter — NEVER waiting on AI.
 */
class SmsDeliverReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_DELIVER_ACTION) {
            return
        }
        val appContext = context.applicationContext
        if (!SmsProviderHelper.isDefaultSmsApp(appContext)) {
            SmsBridgeBus.notifyRoleChanged(false)
            return
        }

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (messages.isNullOrEmpty()) return

        val subId = resolveSubscriptionId(intent)
        val pendingResult = goAsync()

        Thread {
            try {
                // Reassemble multi-part PDUs grouped by sender address.
                val grouped = LinkedHashMap<String, StringBuilder>()
                val timestamps = HashMap<String, Long>()
                for (sms in messages) {
                    val sender = sms.displayOriginatingAddress
                        ?: sms.originatingAddress
                        ?: continue
                    val partBody = sms.displayMessageBody ?: sms.messageBody ?: ""
                    grouped.getOrPut(sender) { StringBuilder() }.append(partBody)
                    val ts = sms.timestampMillis.takeIf { it > 0L } ?: System.currentTimeMillis()
                    timestamps.putIfAbsent(sender, ts)
                }

                for ((sender, bodyBuilder) in grouped) {
                    val body = bodyBuilder.toString()
                    val timestampMs = timestamps[sender] ?: System.currentTimeMillis()
                    val insertedDto = SmsProviderHelper.insertIncomingSms(
                        context = appContext,
                        address = sender,
                        body = body,
                        timestampMs = timestampMs,
                        subscriptionId = subId,
                    )
                    val dto = insertedDto ?: SmsMessageDto(
                        id = timestampMs,
                        threadId = try {
                            Telephony.Threads.getOrCreateThreadId(appContext, sender)
                        } catch (_: Throwable) {
                            0L
                        },
                        address = sender,
                        contactName = SmsProviderHelper.lookupContactName(appContext, sender),
                        body = body,
                        timestampMs = timestampMs,
                        isIncoming = true,
                        boxType = Telephony.Sms.MESSAGE_TYPE_INBOX.toLong(),
                        status = SmsStatusDto.RECEIVED,
                        isRead = false,
                        subscriptionId = subId?.takeIf { it > 0 }?.toLong(),
                        isMms = false,
                        attachmentUris = emptyList(),
                        subject = null,
                        errorCode = null,
                    )

                    val otp = SmsNotificationHelper.extractOtp(body)
                    SmsNotificationHelper.postIncomingSmsNotification(
                        context = appContext,
                        message = dto,
                        otpCode = otp,
                    )
                    SmsBridgeBus.notifySmsReceived(dto)
                }
            } finally {
                pendingResult.finish()
            }
        }.start()
    }

    private fun resolveSubscriptionId(intent: Intent): Int? {
        val candidates = listOf(
            "subscription",
            "android.telephony.extra.SUBSCRIPTION_INDEX",
            "subscription_id",
        )
        for (key in candidates) {
            val value = intent.getIntExtra(key, SubscriptionManager.INVALID_SUBSCRIPTION_ID)
            if (value != SubscriptionManager.INVALID_SUBSCRIPTION_ID && value > 0) {
                return value
            }
        }
        return null
    }
}
