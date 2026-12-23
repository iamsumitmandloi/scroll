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
        val notification = MmsPdu.parseNotificationInd(pduData)
        val sender = notification.from ?: "MMS"
        val subId = intent.getIntExtra("subscription", -1).takeIf { it >= 0 }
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

                // 1. Save a "waiting to download" row first so the MMS is
                //    never lost, even if the download below fails.
                val mmsId = MmsProviderWriter.insertNotificationInd(
                    appContext,
                    threadId,
                    notification,
                    sender,
                    subId,
                )

                // 2. Fetch the real message; MmsDownloadedReceiver saves the
                //    parts and posts the notification with the content.
                val location = notification.contentLocation
                val started = mmsId > 0L && location != null &&
                    MmsProviderWriter.startDownload(
                        appContext,
                        mmsId,
                        location,
                        threadId,
                        sender,
                        subId,
                    )

                if (!started) {
                    val preview = notification.subject?.takeIf { it.isNotBlank() }
                        ?: "New multimedia message (not downloaded)"
                    SmsNotificationHelper.postIncomingMmsNotification(
                        context = appContext,
                        address = sender,
                        previewText = preview,
                        threadId = threadId,
                    )
                    val nowMs = System.currentTimeMillis()
                    SmsBridgeBus.notifySmsReceived(
                        SmsMessageDto(
                            id = if (mmsId > 0L) -mmsId else -nowMs,
                            threadId = threadId,
                            address = sender,
                            contactName = SmsProviderHelper.lookupContactName(appContext, sender),
                            body = preview,
                            timestampMs = nowMs,
                            isIncoming = true,
                            boxType = Telephony.Mms.MESSAGE_BOX_INBOX.toLong(),
                            status = SmsStatusDto.RECEIVED,
                            isRead = false,
                            subscriptionId = subId?.toLong(),
                            isMms = true,
                            attachmentUris = emptyList(),
                            subject = notification.subject,
                            errorCode = null,
                        )
                    )
                }
            } finally {
                pendingResult.finish()
            }
        }.start()
    }
}
