package com.sumit.scroll

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * Default SMS App BroadcastReceiver for `android.provider.Telephony.WAP_PUSH_DELIVER`
 * with MIME type `application/vnd.wap.mms-message`.
 */
class MmsDeliverReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.WAP_PUSH_DELIVER_ACTION) {
            return
        }
        val appContext = context.applicationContext
        if (!SmsProviderHelper.isDefaultSmsApp(appContext)) {
            SmsBridgeBus.notifyRoleChanged(false)
            return
        }

        val pduData = intent.getByteArrayExtra("data")
        val parsed = MmsPduHelper.parseWapPushSummary(pduData)
        val sender = parsed.from ?: "MMS"
        val preview = parsed.subject?.takeIf { it.isNotBlank() } ?: "New multimedia message"
        val pendingResult = goAsync()

        Thread {
            try {
                val threadId = try {
                    if (sender != "MMS") {
                        Telephony.Threads.getOrCreateThreadId(appContext, sender)
                    } else {
                        0L
                    }
                } catch (_: Throwable) {
                    0L
                }
                SmsNotificationHelper.postIncomingMmsNotification(
                    context = appContext,
                    address = sender,
                    previewText = preview,
                    threadId = threadId,
                )
                val nowMs = System.currentTimeMillis()
                SmsBridgeBus.notifySmsReceived(
                    SmsMessageDto(
                        id = -nowMs,
                        threadId = threadId,
                        address = sender,
                        contactName = SmsProviderHelper.lookupContactName(appContext, sender),
                        body = preview,
                        timestampMs = nowMs,
                        isIncoming = true,
                        boxType = Telephony.Mms.MESSAGE_BOX_INBOX.toLong(),
                        status = SmsStatusDto.RECEIVED,
                        isRead = false,
                        subscriptionId = null,
                        isMms = true,
                        attachmentUris = emptyList(),
                        subject = parsed.subject,
                        errorCode = null,
                    )
                )
            } finally {
                pendingResult.finish()
            }
        }.start()
    }
}
